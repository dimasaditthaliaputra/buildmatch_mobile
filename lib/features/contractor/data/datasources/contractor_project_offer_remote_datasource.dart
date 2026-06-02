import '../../../../../services/supabase_service.dart';
import '../../../../core/error/exceptions.dart';
import '../models/contractor_project_offer_model.dart';

const _kProjectBidsTable = 'project_bids';

abstract class ContractorProjectOfferRemoteDataSource {
  Future<ContractorProjectOfferModel> ajukanPenawaran(Map<String, dynamic> data);
}

class PenawaranRemoteDataSourceImpl implements ContractorProjectOfferRemoteDataSource {
  @override
  Future<ContractorProjectOfferModel> ajukanPenawaran(Map<String, dynamic> data) async {
    try {
      final client = SupabaseService.client;
      final user = client.auth.currentUser;
      String contractorId;
      if (user == null) {
        // --- KODE ASLI (Jangan dihapus, aktifkan nanti untuk production) ---
        throw ServerException('Anda harus login terlebih dahulu');
        
        // --- KODE TESTING (Fallback tanpa login) ---
        //contractorId = 'e4444444-4444-4444-d444-444444444444'; // Gunakan mock UUID (Contoh: Akun Joko Susilo)
      } else {
        contractorId = user.id;
      }

      final DateTime estimasiWaktu = DateTime.tryParse(data['estimasi_waktu'] ?? '') ?? DateTime.now();
      final int durationDays = estimasiWaktu.difference(DateTime.now()).inDays.abs();
      // Untuk proposed_budget, karena UI menyediakan range, kita gunakan rata-rata atau nilai maksimum/minimum.
      // Kita gunakan budget_min sebagai representasi budget utama (bisa juga budget_max).
      final int proposedBudget = data['budget_min'] ?? 0;
      
      final payload = {
        'project_id': data['project_id'],
        'professional_id': contractorId,
        'budget_min': data['budget_min'] ?? 0,
        'budget_max': data['budget_max'] ?? 0,
        'cover_letter': data['pesan'] ?? '',
        'estimated_duration_days': durationDays,
        'status': 'pending', // Sesuai dengan enum di DB
      };

      final response = await client
          .from(_kProjectBidsTable)
          .insert(payload)
          .select()
          .single();

      return ContractorProjectOfferModel.fromJson(response);
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('Gagal mengirim penawaran: ${e.toString()}');
    }
  }
}