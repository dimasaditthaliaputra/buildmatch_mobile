import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../models/rating_stat_model.dart';
import '../models/review_model.dart';

abstract class RatingRemoteDataSource {
  Future<RatingStatModel> getRatingStats();
  Future<List<ReviewModel>> getReviews({String filter = 'all'});
}

class RatingRemoteDataSourceImpl implements RatingRemoteDataSource {
  final SupabaseClient client;

  RatingRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<RatingStatModel> getRatingStats() async {
    final user = client.auth.currentUser;
    if (user == null) {
      throw const ServerException('User tidak terautentikasi.');
    }
    final userId = user.id;

    try {
      // 1. Fetch average_rating and total_reviews from user_rating_stats view
      final statsResponse = await client
          .from('user_rating_stats')
          .select('average_rating, total_reviews')
          .eq('reviewee_id', userId)
          .maybeSingle();

      double averageRating = 0.0;
      int totalReviews = 0;

      if (statsResponse != null) {
        averageRating = (statsResponse['average_rating'] as num?)?.toDouble() ?? 0.0;
        totalReviews = statsResponse['total_reviews'] as int? ?? 0;
      }

      // 2. Fetch all reviews for this reviewee to compute other stats
      final reviewsResponse = await client
          .from('project_reviews')
          .select('rating, image_url')
          .eq('reviewee_id', userId);

      final reviewsList = reviewsResponse as List<dynamic>? ?? [];

      int totalSatisfied = 0;
      int totalWithPhotos = 0;
      final Map<int, int> ratingCounts = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

      for (final review in reviewsList) {
        final ratingVal = (review['rating'] as num?)?.toInt() ?? 0;
        final imageUrl = review['image_url'] as String?;

        if (ratingVal >= 4) {
          totalSatisfied++;
        }
        if (imageUrl != null && imageUrl.isNotEmpty) {
          totalWithPhotos++;
        }
        if (ratingVal >= 1 && ratingVal <= 5) {
          ratingCounts[ratingVal] = (ratingCounts[ratingVal] ?? 0) + 1;
        }
      }

      return RatingStatModel(
        averageRating: averageRating,
        totalReviews: totalReviews,
        totalSatisfied: totalSatisfied,
        totalWithPhotos: totalWithPhotos,
        ratingCounts: ratingCounts,
      );
    } catch (e) {
      throw ServerException('Gagal memuat statistik rating: $e');
    }
  }

  @override
  Future<List<ReviewModel>> getReviews({String filter = 'all'}) async {
    final user = client.auth.currentUser;
    if (user == null) {
      throw const ServerException('User tidak terautentikasi.');
    }
    final userId = user.id;

    try {
      dynamic query = client.from('project_reviews').select('''
        id,
        rating,
        comment,
        image_url,
        created_at,
        users!project_reviews_reviewer_id_fkey (
          full_name,
          avatar_url
        )
      ''').eq('reviewee_id', userId);

      if (filter == 'satisfied') {
        query = query.gte('rating', 4);
      } else if (filter == 'with_photos') {
        query = query.not('image_url', 'is', null).neq('image_url', '');
      }

      if (filter == 'highest') {
        query = query.order('rating', ascending: false).order('created_at', ascending: false);
      } else if (filter == 'lowest') {
        query = query.order('rating', ascending: true).order('created_at', ascending: false);
      } else {
        query = query.order('created_at', ascending: false);
      }

      final response = await query;
      final reviewsList = response as List<dynamic>? ?? [];

      return reviewsList.map((json) {
        final reviewer = json['users'] as Map<String, dynamic>? ?? {};
        final imageUrl = json['image_url'] as String?;
        final List<String> photos = imageUrl != null && imageUrl.isNotEmpty ? [imageUrl] : [];

        return ReviewModel(
          id: json['id'] as String? ?? '',
          clientName: reviewer['full_name'] as String? ?? 'Pengguna Anonim',
          clientAvatarUrl: reviewer['avatar_url'] as String?,
          rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
          createdAt: json['created_at'] != null 
              ? DateTime.parse(json['created_at']).toLocal()
              : DateTime.now(),
          content: json['comment'] as String? ?? '',
          tags: const [],
          photos: photos,
        );
      }).toList();
    } catch (e) {
      throw ServerException('Gagal memuat ulasan: $e');
    }
  }
}
