-- Trigger Function untuk membuat Payout saat Milestone Selesai (Completed)
CREATE OR REPLACE FUNCTION public.handle_milestone_completed()
RETURNS TRIGGER AS $$
DECLARE
  v_transaction_id UUID;
  v_recipient_id UUID;
  v_net_amount NUMERIC;
BEGIN
  -- Pastikan status milestone diubah menjadi completed
  IF NEW.status = 'completed' AND (OLD.status IS NULL OR OLD.status != 'completed') THEN
    
    -- Cari transaksi sukses yang terkait dengan milestone ini
    SELECT id, sender_id, net_amount INTO v_transaction_id, v_recipient_id, v_net_amount
    FROM public.transactions
    WHERE milestone_id = NEW.id AND status = 'success'
    LIMIT 1;

    -- Cari ID penerima (kontraktor / arsitek proyek)
    SELECT 
      CASE 
        WHEN p.contractor_id IS NOT NULL THEN p.contractor_id
        ELSE p.architect_id
      END INTO v_recipient_id
    FROM public.projects p
    WHERE p.id = NEW.project_id;

    -- Jika transaksi ditemukan dan penerima ada, buat entri payout pending
    IF v_transaction_id IS NOT NULL AND v_recipient_id IS NOT NULL THEN
      INSERT INTO public.payouts (
        transaction_id,
        recipient_id,
        amount,
        status,
        created_at,
        updated_at
      ) VALUES (
        v_transaction_id,
        v_recipient_id,
        COALESCE(v_net_amount, 0), -- Menggunakan nominal bersih setelah platform fee
        'pending',
        NOW(),
        NOW()
      );
    END IF;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Daftarkan trigger ke tabel milestones jika belum ada
DROP TRIGGER IF EXISTS trg_milestone_completed ON public.milestones;
CREATE TRIGGER trg_milestone_completed
  AFTER UPDATE OF status ON public.milestones
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_milestone_completed();
