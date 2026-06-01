import '../../domain/entities/portfolio_entity.dart';

class PortfolioModel extends PortfolioEntity {
  const PortfolioModel({
    required super.id,
    required super.professionalId,
    required super.title,
    required super.description,
    super.imageUrl,
    required super.createdAt,
  });

  factory PortfolioModel.fromJson(Map<String, dynamic> json) {
    return PortfolioModel(
      id: json['id'] as String? ?? '',
      professionalId: json['professional_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'professional_id': professionalId,
      'title': title,
      'description': description,
      'image_url': imageUrl,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}
