import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/project_offer_model.dart';
import '../../domain/entities/project_offer_entity.dart';

abstract class ProjectOffersRemoteDataSource {
  Future<List<ProjectOfferModel>> getProjectOffers(String projectId);
  Future<void> acceptBid({
    required String bidId,
    required String projectId,
    required String professionalId,
    required ProjectOfferRole role,
  });
}

class ProjectOffersRemoteDataSourceImpl implements ProjectOffersRemoteDataSource {
  final SupabaseClient _client;

  ProjectOffersRemoteDataSourceImpl({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  @override
  Future<List<ProjectOfferModel>> getProjectOffers(String projectId) async {
    try {
      // 1. Ambil data penawaran (bids) dan informasi profil user (users)
      final bidsResponse = await _client
          .from('project_bids')
          .select('''
            id,
            professional_id,
            cover_letter,
            status,
            estimated_duration_days,
            budget_min,
            budget_max,
            created_at,
            users!project_bids_professional_id_fkey (
              full_name,
              avatar_url,
              role_id
            )
          ''')
          .eq('project_id', projectId)
          .order('created_at', ascending: false);

      final bidsList = bidsResponse as List;
      if (bidsList.isEmpty) return [];

      // 2. Kumpulkan semua ID profesional untuk mengambil rating mereka sekaligus
      final professionalIds = bidsList
          .map((json) => json['professional_id'] as String)
          .toSet()
          .toList();

      final Map<String, Map<String, dynamic>> ratingsMap = {};
      if (professionalIds.isNotEmpty) {
        final statsResponse = await _client
            .from('user_rating_stats')
            .select('reviewee_id, average_rating, total_reviews')
            .inFilter('reviewee_id', professionalIds);

        for (var stats in statsResponse as List) {
          final statsMap = stats as Map<String, dynamic>;
          final id = statsMap['reviewee_id'] as String;
          ratingsMap[id] = statsMap;
        }
      }

      // 3. Gabungkan data penawaran dengan data rating yang sudah diambil
      return bidsList.map((bidJson) {
        final bidMap = bidJson as Map<String, dynamic>;
        final profId = bidMap['professional_id'] as String;
        final ratingStats = ratingsMap[profId];

        final combinedJson = {
          ...bidMap,
          'user_rating_stats': ratingStats,
        };

        return ProjectOfferModel.fromJson(combinedJson);
      }).toList();
    } catch (_) {
      throw Exception('Terjadi kesalahan');
    }
  }

  @override
  Future<void> acceptBid({
    required String bidId,
    required String projectId,
    required String professionalId,
    required ProjectOfferRole role,
  }) async {
    try {
      // 1. Update status bid menjadi accepted
      await _client
          .from('project_bids')
          .update({'status': 'accepted', 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', bidId);

      // 2. Update project: set status in_progress + FK architect/contractor sesuai role
      final projectUpdate = <String, dynamic>{
        'status': 'in_progress',
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (role == ProjectOfferRole.architect) {
        projectUpdate['architect_id'] = professionalId;
      } else {
        projectUpdate['contractor_id'] = professionalId;
      }

      await _client
          .from('projects')
          .update(projectUpdate)
          .eq('id', projectId);
    } catch (_) {
      throw Exception('Terjadi kesalahan');
    }
  }
}
