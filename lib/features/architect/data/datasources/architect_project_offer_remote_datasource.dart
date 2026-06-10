import '../../../../../services/supabase_service.dart';
import '../../../../core/error/exceptions.dart';
import '../models/architect_project_offer_model.dart';

const _kProjectBidsTable = 'project_bids';

abstract class ArchitectProjectOfferRemoteDataSource {
  Future<ArchitectProjectOfferModel> ajukanPenawaran(Map<String, dynamic> data);
}

class ArchitectPenawaranRemoteDataSourceImpl implements ArchitectProjectOfferRemoteDataSource {
  @override
  Future<ArchitectProjectOfferModel> ajukanPenawaran(Map<String, dynamic> data) async {
    try {
      final client = SupabaseService.client;
      final user = client.auth.currentUser;
      
      String architectId = ''; // Gunakan camelCase dan inisialisasi awal agar aman
      
      if (user == null) {
        // --- KODE ASLI (Jangan dihapus, aktifkan nanti untuk production) ---
        throw ServerException('Anda harus login terlebih dahulu');
        
        // --- KODE TESTING (Jika ingin testing tanpa login, comment 'throw' di atas dan uncomment di bawah) ---
        // architectId = 'e4444444-4444-4444-d444-444444444444'; 
      } else {
        architectId = user.id;
      }

      final DateTime estimasiWaktu = DateTime.tryParse(data['estimasi_waktu'] ?? '') ?? DateTime.now();
      final int durationDays = estimasiWaktu.difference(DateTime.now()).inDays.abs();
      
      final payload = {
        'project_id': data['project_id'],
        'professional_id': architectId,
        'budget_min': data['budget_min'] ?? 0,
        'budget_max': data['budget_max'] ?? 0,
        'cover_letter': data['pesan'] ?? '',
        'estimated_duration_days': durationDays,
        'status': 'pending',
      };

      final response = await client
          .from(_kProjectBidsTable)
          .insert(payload)
          .select()
          .single();

      return ArchitectProjectOfferModel.fromJson(response);
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('Gagal mengirim penawaran. Silakan coba lagi nanti.');
    }
  }
}