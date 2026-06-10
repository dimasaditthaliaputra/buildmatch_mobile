import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Handle CORS preflight request
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  // Handle browser check (GET request)
  if (req.method === 'GET') {
    return new Response(
      JSON.stringify({ status: 'active', message: 'Midtrans Webhook is running. Send POST requests here.' }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 200 }
    )
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    const payload = await req.json()
    
    // Ambil kredensial dan signature
    const serverKey = Deno.env.get('MIDTRANS_SERVER_KEY') ?? ''
    const orderId = payload.order_id
    const statusCode = payload.status_code
    const grossAmount = payload.gross_amount
    const midtransSignature = payload.signature_key

    // Validasi Signature Key dari Midtrans
    const inputStr = `${orderId}${statusCode}${grossAmount}${serverKey}`
    
    // Hash SHA-512 menggunakan Web Crypto API
    const encoder = new TextEncoder()
    const data = encoder.encode(inputStr)
    const hashBuffer = await crypto.subtle.digest("SHA-512", data)
    const hashArray = Array.from(new Uint8Array(hashBuffer))
    const localSignature = hashArray.map(b => b.toString(16).padStart(2, '0')).join('')

    if (localSignature !== midtransSignature) {
      return new Response(JSON.stringify({ error: 'Signature key mismatch/invalid' }), { status: 403 })
    }

    // Pemetaan status Midtrans ke DB
    const transactionStatus = payload.transaction_status
    const fraudStatus = payload.fraud_status
    let dbStatus: 'pending' | 'success' | 'failed' = 'pending'

    if (transactionStatus === 'capture') {
      if (fraudStatus === 'challenge') {
        dbStatus = 'pending'
      } else if (fraudStatus === 'accept') {
        dbStatus = 'success'
      }
    } else if (transactionStatus === 'settlement') {
      dbStatus = 'success'
    } else if (['cancel', 'deny', 'expire'].includes(transactionStatus)) {
      dbStatus = 'failed'
    } else if (transactionStatus === 'pending') {
      dbStatus = 'pending'
    }

    // Cari transaction terlebih dahulu untuk memeriksa status sebelumnya (idempotensi)
    const { data: existingTx, error: findError } = await supabaseClient
      .from('transactions')
      .select('status, milestone_id, project_id, id, net_amount')
      .eq('external_id', orderId)
      .maybeSingle()

    if (findError) throw findError

    if (existingTx) {
      // 1. Update status pada tabel transactions
      const { data: updatedTx, error: txError } = await supabaseClient
        .from('transactions')
        .update({
          status: dbStatus,
          payment_method: payload.payment_type,
          updated_at: new Date().toISOString()
        })
        .eq('id', existingTx.id)
        .select()
        .single()

      if (txError) throw txError

      // 2. Hanya jalankan alur update pasca-pembayaran jika transaksi baru saja berhasil (transisi status)
      if (existingTx.status !== 'success' && dbStatus === 'success' && updatedTx.milestone_id) {
        // a. Tandai milestone saat ini sebagai COMPLETED dan LUNAS
        await supabaseClient
          .from('milestones')
          .update({
            payment_status: 'LUNAS',
            status: 'completed',
            completion_percentage: 100.0,
            updated_at: new Date().toISOString()
          })
          .eq('id', updatedTx.milestone_id)

        // b. Aktifkan fase berikutnya (milestone berikutnya secara kronologis)
        const projectId = updatedTx.project_id
        const { data: milestones, error: msError } = await supabaseClient
          .from('milestones')
          .select('id, status, due_date')
          .eq('project_id', projectId)
          .order('due_date', { ascending: true })

        if (!msError && milestones) {
          const currentIndex = milestones.findIndex(m => m.id === updatedTx.milestone_id)
          if (currentIndex !== -1 && currentIndex + 1 < milestones.length) {
            const nextMilestone = milestones[currentIndex + 1]
            if (nextMilestone.status === 'pending') {
              await supabaseClient
                .from('milestones')
                .update({
                  status: 'in_progress',
                  updated_at: new Date().toISOString()
                })
                .eq('id', nextMilestone.id)
            }
          }
        }

        // c. Buat record payout di tabel payouts (dana ditahan / pending di escrow)
        const { data: project, error: projError } = await supabaseClient
          .from('projects')
          .select('contractor_id, architect_id')
          .eq('id', projectId)
          .single()

        if (!projError && project) {
          const recipientId = project.contractor_id || project.architect_id
          if (recipientId) {
            // Periksa dulu apakah payout sudah dibuat untuk milestone ini (atau project DP jika milestone_id null)
            let hasExistingPayout = false
            if (updatedTx.milestone_id) {
              const { data: milestoneTransactions } = await supabaseClient
                .from('transactions')
                .select('id')
                .eq('milestone_id', updatedTx.milestone_id)

              const txIds = milestoneTransactions?.map(t => t.id) || []
              if (txIds.length > 0) {
                const { data: existingPayout } = await supabaseClient
                  .from('payouts')
                  .select('id')
                  .in('transaction_id', txIds)
                  .maybeSingle()
                if (existingPayout) {
                  hasExistingPayout = true
                }
              }
            } else {
              const { data: dpTransactions } = await supabaseClient
                .from('transactions')
                .select('id')
                .eq('project_id', projectId)
                .eq('type', 'dp')

              const txIds = dpTransactions?.map(t => t.id) || []
              if (txIds.length > 0) {
                const { data: existingPayout } = await supabaseClient
                  .from('payouts')
                  .select('id')
                  .in('transaction_id', txIds)
                  .maybeSingle()
                if (existingPayout) {
                  hasExistingPayout = true
                }
              }
            }

            if (!hasExistingPayout) {
              await supabaseClient
                .from('payouts')
                .insert({
                  transaction_id: updatedTx.id,
                  recipient_id: recipientId,
                  amount: updatedTx.net_amount,
                  status: 'pending',
                  created_at: new Date().toISOString(),
                  updated_at: new Date().toISOString()
                })
            }
          }
        }
      }
    }

    return new Response(JSON.stringify({ status: 'success', dbStatus }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 200,
    })

  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 500,
    })
  }
})
