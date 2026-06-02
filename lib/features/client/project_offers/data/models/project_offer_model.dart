import '../../domain/entities/project_offer_entity.dart';

class ProjectOfferModel extends ProjectOfferEntity {
  const ProjectOfferModel({
    required super.id,
    required super.professionalId,
    required super.professionalName,
    super.avatarUrl,
    required super.role,
    required super.averageRating,
    required super.totalReviews,
    super.budgetMin,
    super.budgetMax,
    super.estimatedDurationDays,
    super.coverLetter,
    required super.status,
    required super.createdAt,
  });

  /// Mapping dari join query:
  /// project_bids
  ///   -> users (via professional_id) as professional
  ///   -> user_rating_stats (via professional_id) as rating_stats
  factory ProjectOfferModel.fromJson(Map<String, dynamic> json) {
    final userJson = json['users'] as Map<String, dynamic>? ?? {};
    final ratingJson = json['user_rating_stats'] as Map<String, dynamic>?;

    // Tentukan role dari role_id user: 3 = arsitek, 4 = kontraktor
    final roleId = userJson['role_id'] as int? ?? 4;
    final role = roleId == 3 ? ProjectOfferRole.architect : ProjectOfferRole.contractor;

    // Parse status bid
    final statusStr = json['status'] as String? ?? 'pending';
    ProjectBidStatus status;
    switch (statusStr) {
      case 'accepted':
        status = ProjectBidStatus.accepted;
        break;
      case 'rejected':
        status = ProjectBidStatus.rejected;
        break;
      default:
        status = ProjectBidStatus.pending;
    }

    return ProjectOfferModel(
      id: json['id'] as String,
      professionalId: json['professional_id'] as String,
      professionalName: userJson['full_name'] as String? ?? 'Profesional',
      avatarUrl: userJson['avatar_url'] as String?,
      role: role,
      averageRating: (ratingJson?['average_rating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: (ratingJson?['total_reviews'] as int?) ?? 0,
      budgetMin: (json['budget_min'] as int?),
      budgetMax: (json['budget_max'] as int?),
      estimatedDurationDays: json['estimated_duration_days'] as int?,
      coverLetter: json['cover_letter'] as String?,
      status: status,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
