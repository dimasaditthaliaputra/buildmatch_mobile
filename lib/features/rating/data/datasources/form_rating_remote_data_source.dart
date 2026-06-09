import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../models/form_rating_model.dart';

abstract class FormRatingRemoteDataSource {
  Future<FormRatingModel> saveRating(FormRatingModel model);
}

class FormRatingRemoteDataSourceImpl implements FormRatingRemoteDataSource {
  final SupabaseClient client;

  FormRatingRemoteDataSourceImpl({SupabaseClient? client})
    : client = client ?? Supabase.instance.client;

  @override
  Future<FormRatingModel> saveRating(FormRatingModel model) async {
    try {
      final currentUser = client.auth.currentUser;
      if (currentUser == null) {
        throw const ServerException('User tidak terautentikasi.');
      }
      final reviewerId = currentUser.id;

      final adminClient = SupabaseClient(
        SupabaseConstants.url,
        SupabaseConstants.anonKey,
      );

      final projectResponse = await adminClient
          .from('projects')
          .select('client_id, architect_id, contractor_id')
          .eq('id', model.clientId)
          .single();

      final String? projectIdClientId = projectResponse['client_id'] as String?;
      final String? projectIdArchitectId =
          projectResponse['architect_id'] as String?;
      final String? projectIdContractorId =
          projectResponse['contractor_id'] as String?;

      String? revieweeId;
      if (reviewerId == projectIdClientId) {
        final target = model.targetRole?.toLowerCase() ?? '';
        if (target == 'architect' || target == 'arsitek') {
          revieweeId = projectIdArchitectId;
        } else if (target == 'contractor' || target == 'kontraktor') {
          revieweeId = projectIdContractorId;
        } else {
          revieweeId = projectIdArchitectId ?? projectIdContractorId;
        }
      } else {
        revieweeId = projectIdClientId;
      }

      if (revieweeId == null) {
        throw const ServerException('Gagal menyimpan rating.');
      }

      final payload = {
        'project_id': model.clientId,
        'reviewer_id': reviewerId,
        'reviewee_id': revieweeId,
        'rating': model.rating,
        'comment': model.description,
        'image_url': model.fileUrl,
      };

      final response = await adminClient
          .from('project_reviews')
          .upsert(payload, onConflict: 'project_id, reviewer_id')
          .select()
          .single();
      return FormRatingModel.fromJson(response);
    } catch (e) {
      debugPrint('Error saving rating: $e');
      throw ServerException('Gagal menyimpan rating: $e');
    }
  }
}

