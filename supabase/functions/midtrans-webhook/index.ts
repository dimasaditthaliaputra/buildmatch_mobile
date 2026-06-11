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
      .select('status, milestone_id, progress_id, project_id, id, net_amount')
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
      if (existingTx.status !== 'success' && dbStatus === 'success') {
        const projectId = updatedTx.project_id

        if (updatedTx.progress_id) {
          // A. Pembayaran untuk progress item tertentu (Milestone Pembangunan)
          
          // 1. Update status pembayaran progress item ini
          await supabaseClient
            .from('milestone_progresses')
            .update({
              payment_status: 'LUNAS',
              updated_at: new Date().toISOString()
            })
            .eq('id', updatedTx.progress_id)

          // 2. Ambil seluruh progress item untuk milestone ini
          const { data: progresses, error: progError } = await supabaseClient
            .from('milestone_progresses')
            .select('id, payment_status, percentage')
            .eq('milestone_id', updatedTx.milestone_id)

          if (!progError && progresses) {
            // Sort progress items by percentage to calculate increments correctly
            const sorted = [...progresses].sort((a, b) => Number(a.percentage) - Number(b.percentage));

            let lunasSum = 0;
            let totalSum = 0;
            let allLunas = true;

            for (let i = 0; i < sorted.length; i++) {
              const currentPct = Number(sorted[i].percentage);
              const prevPct = i > 0 ? Number(sorted[i - 1].percentage) : 0;
              const increment = currentPct - prevPct;

              if (increment > 0) {
                totalSum += increment;
                if (sorted[i].payment_status === 'LUNAS') {
                  lunasSum += increment;
                } else {
                  allLunas = false;
                }
              }
            }

            const calculatedPercentage = totalSum > 0 ? (lunasSum / totalSum) : 0;
            const hasReached100 = sorted.length > 0 && Number(sorted[sorted.length - 1].percentage) >= 1.0;

            // Update completion_percentage di milestone
            await supabaseClient
              .from('milestones')
              .update({
                completion_percentage: calculatedPercentage * 100,
                updated_at: new Date().toISOString()
              })
              .eq('id', updatedTx.milestone_id)

            // Jika semua progress sudah LUNAS dan mencapai 100%, tandai milestone COMPLETED
            if (allLunas && hasReached100) {
              await supabaseClient
                .from('milestones')
                .update({
                  payment_status: 'LUNAS',
                  status: 'completed',
                  completion_percentage: 100.0,
                  updated_at: new Date().toISOString()
                })
                .eq('id', updatedTx.milestone_id)

              // Aktifkan milestone berikutnya
              const { data: milestones, error: msError } = await supabaseClient
                .from('milestones')
                .select('id, status, due_date')
                .eq('project_id', projectId)
                .order('due_date', { ascending: true })

              if (!msError && milestones) {
                const currentIndex = milestones.findIndex(m => m.id === updatedTx.milestone_id)
                if (currentIndex !== -1 && currentIndex + 1 < milestones.length) {
                  const nextMilestone = milestones[currentIndex + 1]
                  if (nextMilestone.status === 'pending' || nextMilestone.status === 'belum mulai' || nextMilestone.status === 'not started') {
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
            }
          }
        } else if (updatedTx.milestone_id) {
          // B. Pembayaran langsung pada milestone (Milestone Non-Pembangunan / DP)
          
          // Tandai milestone saat ini sebagai COMPLETED dan LUNAS
          await supabaseClient
            .from('milestones')
            .update({
              payment_status: 'LUNAS',
              status: 'completed',
              completion_percentage: 100.0,
              updated_at: new Date().toISOString()
            })
            .eq('id', updatedTx.milestone_id)

          // Aktifkan fase berikutnya (milestone berikutnya secara kronologis)
          const { data: milestones, error: msError } = await supabaseClient
            .from('milestones')
            .select('id, status, due_date')
            .eq('project_id', projectId)
            .order('due_date', { ascending: true })

          if (!msError && milestones) {
            const currentIndex = milestones.findIndex(m => m.id === updatedTx.milestone_id)
            if (currentIndex !== -1 && currentIndex + 1 < milestones.length) {
              const nextMilestone = milestones[currentIndex + 1]
              if (nextMilestone.status === 'pending' || nextMilestone.status === 'belum mulai' || nextMilestone.status === 'not started') {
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
            // Periksa apakah payout sudah dibuat untuk transaksi ini
            const { data: existingPayout } = await supabaseClient
              .from('payouts')
              .select('id')
              .eq('transaction_id', updatedTx.id)
              .maybeSingle()

            if (!existingPayout) {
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

        // d. Pengecekan penyelesaian proyek otomatis jika semua milestone telah selesai
        const { data: incompleteMilestones, error: countError } = await supabaseClient
          .from('milestones')
          .select('id')
          .eq('project_id', projectId)
          .neq('status', 'completed')

        if (!countError && incompleteMilestones && incompleteMilestones.length === 0) {
          await supabaseClient
            .from('projects')
            .update({
              status: 'completed',
              end_date: new Date().toISOString().split('T')[0],
              updated_at: new Date().toISOString()
            })
            .eq('id', projectId)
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
