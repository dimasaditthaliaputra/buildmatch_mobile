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

    // 1. Cari & Update record di tabel transactions
    const { data: updatedTx, error: txError } = await supabaseClient
      .from('transactions')
      .update({
        status: dbStatus,
        payment_method: payload.payment_type,
        updated_at: new Date().toISOString()
      })
      .eq('external_id', orderId)
      .select()
      .maybeSingle()

    if (txError) throw txError

    // 2. Jika transaksi sukses, update juga status pembayaran milestone terkait
    if (dbStatus === 'success' && updatedTx?.milestone_id) {
      await supabaseClient
        .from('milestones')
        .update({
          payment_status: 'LUNAS',
          status: 'in_progress' // Mengubah status menjadi AKTIF agar kontraktor bisa mulai bekerja
        })
        .eq('id', updatedTx.milestone_id)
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
