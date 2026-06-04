import '../../domain/entities/form_rating_entity.dart';

class FormRatingModel extends FormRatingEntity {
  const FormRatingModel({
    required super.clientId,
    required super.clientName,
    super.clientImageUrl,
    required super.rating,
    required super.description,
    super.fileUrl,
    super.targetRole,
  });

  factory FormRatingModel.fromJson(Map<String, dynamic> json) {
    return FormRatingModel(
      clientId: json['project_id'] as String? ?? '',
      clientName: json['client_name'] as String? ?? '',
      clientImageUrl: json['client_image_url'] as String?,
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      description: json['comment'] as String? ?? '',
      fileUrl: json['image_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'project_id': clientId,
      'rating': rating,
      'comment': description,
      'image_url': fileUrl,
    };
  }

  factory FormRatingModel.fromEntity(FormRatingEntity entity) {
    return FormRatingModel(
      clientId: entity.clientId,
      clientName: entity.clientName,
      clientImageUrl: entity.clientImageUrl,
      rating: entity.rating,
      description: entity.description,
      fileUrl: entity.fileUrl,
      targetRole: entity.targetRole,
    );
  }
}
