import 'package:equatable/equatable.dart';

enum ProjectOfferRole { architect, contractor }

enum ProjectBidStatus { pending, accepted, rejected }

class ProjectOfferEntity extends Equatable {
  final String id; // project_bids.id
  final String professionalId; // project_bids.professional_id
  final String professionalName; // users.full_name
  final String? avatarUrl; // users.avatar_url
  final ProjectOfferRole role; // derived from users.role_id (3=architect, 4=contractor)
  final double averageRating; // user_rating_stats.average_rating
  final int totalReviews; // user_rating_stats.total_reviews
  final int? budgetMin; // project_bids.budget_min
  final int? budgetMax; // project_bids.budget_max
  final int? estimatedDurationDays; // project_bids.estimated_duration_days
  final String? coverLetter; // project_bids.cover_letter
  final ProjectBidStatus status; // project_bids.status
  final DateTime createdAt; // project_bids.created_at

  const ProjectOfferEntity({
    required this.id,
    required this.professionalId,
    required this.professionalName,
    this.avatarUrl,
    required this.role,
    required this.averageRating,
    required this.totalReviews,
    this.budgetMin,
    this.budgetMax,
    this.estimatedDurationDays,
    this.coverLetter,
    required this.status,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        professionalId,
        professionalName,
        avatarUrl,
        role,
        averageRating,
        totalReviews,
        budgetMin,
        budgetMax,
        estimatedDurationDays,
        coverLetter,
        status,
        createdAt,
      ];
}
