import '../../domain/entities/portfolio_entity.dart';

class PortfolioModel extends PortfolioEntity {
  const PortfolioModel({
    required super.id,
    required super.professionalId,
    required super.title,
    required super.description,
    required super.imagePaths,
    required super.createdAt,
  });

  factory PortfolioModel.fromJson(Map<String, dynamic> json) {
    final String imageUrlVal = json['image_url'] as String? ?? '';
    final List<String> paths = imageUrlVal.isNotEmpty 
        ? imageUrlVal.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList()
        : [];

    return PortfolioModel(
      id: json['id'] as String? ?? '',
      professionalId: json['professional_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      imagePaths: paths,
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
      'image_url': imagePaths.join(','),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}
