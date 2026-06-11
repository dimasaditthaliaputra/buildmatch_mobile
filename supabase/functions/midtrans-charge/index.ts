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

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    // Ambil data request body
    const { milestone_id, progress_id, project_id, sender_id, amount } = await req.json()

    if (!milestone_id || !project_id || !sender_id || !amount) {
      throw new Error("Missing required parameters: milestone_id, project_id, sender_id, amount");
    }

    // 1. Hitung platform fee (misal 5% dari pembayaran)
    const platformFeePercentage = 5.00
    const platform_fee = Math.round(amount * (platformFeePercentage / 100))
    const net_amount = amount - platform_fee

    // 2. Generate order_id unik untuk Midtrans
    const idForExt = progress_id ? progress_id : milestone_id
    const external_id = `BM-${idForExt.substring(0, 8)}-${Date.now()}`

    // 3. Simpan transaksi pending ke Database
    const { data: txData, error: txError } = await supabaseClient
      .from('transactions')
      .insert({
        project_id,
        milestone_id,
        progress_id: progress_id || null,
        sender_id,
        amount,
        platform_fee,
        net_amount,
        type: 'milestone',
        status: 'pending',
        external_id
      })
      .select()
      .single()

    if (txError) throw txError

    // 4. Request token ke Midtrans Snap API
    const isProduction = Deno.env.get('MIDTRANS_IS_PRODUCTION') === 'true'
    const midtransUrl = isProduction
      ? 'https://app.midtrans.com/snap/v1/transactions'
      : 'https://app.sandbox.midtrans.com/snap/v1/transactions'

    const serverKey = Deno.env.get('MIDTRANS_SERVER_KEY') ?? ''
    const base64Auth = btoa(serverKey + ':')

    const response = await fetch(midtransUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': `Basic ${base64Auth}`
      },
      body: JSON.stringify({
        transaction_details: {
          order_id: external_id,
          gross_amount: amount
        },
        credit_card: {
          secure: true
        }
      })
    })

    const midtransResult = await response.json()

    if (!response.ok) {
      throw new Error(`Midtrans API error: ${midtransResult.error_messages?.join(', ') || 'Unknown error'}`)
    }

    // 5. Update transaksi dengan payment_url dari Midtrans
    await supabaseClient
      .from('transactions')
      .update({
        payment_url: midtransResult.redirect_url,
      })
      .eq('id', txData.id)

    return new Response(
      JSON.stringify({ 
        token: midtransResult.token, 
        redirect_url: midtransResult.redirect_url,
        transaction_id: txData.id
      }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 200 }
    )

  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 400,
    })
  }
})
