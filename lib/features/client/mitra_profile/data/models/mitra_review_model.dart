import '../../domain/entities/mitra_review_entity.dart';

class MitraReviewModel extends MitraReviewEntity {
  const MitraReviewModel({
    required super.id,
    required super.reviewerName,
    super.reviewerAvatar,
    required super.rating,
    required super.text,
  });

  factory MitraReviewModel.fromJson(Map<String, dynamic> json) {
    return MitraReviewModel(
      id: json['id'] as String? ?? '',
      reviewerName: json['reviewer_name'] as String? ?? 'Pengguna',
      reviewerAvatar: json['reviewer_avatar'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      text: json['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reviewer_name': reviewerName,
      'reviewer_avatar': reviewerAvatar,
      'rating': rating,
      'text': text,
    };
  }
}
