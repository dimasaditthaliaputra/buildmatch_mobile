import '../../domain/entities/portofolio_entity.dart';

class PortofolioModel extends PortofolioEntity {
  const PortofolioModel({
    required super.id,
    required super.judul,
    required super.deskripsi,
    required super.imagePaths,
    required super.createdAt,
  });

  factory PortofolioModel.fromJson(Map<String, dynamic> json) {
    final String imageUrlVal = json['image_url'] as String? ?? '';
    final List<String> paths = imageUrlVal.isNotEmpty 
        ? imageUrlVal.split(',')
        : [];

    return PortofolioModel(
      id: json['id']?.toString() ?? '',
      judul: json['title'] as String? ?? '',
      deskripsi: json['description'] as String? ?? '',
      imagePaths: paths,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': judul,
      'description': deskripsi,
      'image_url': imagePaths.join(','),
      'created_at': createdAt.toIso8601String(),
    };
  }

  PortofolioModel copyWith({
    String? id,
    String? judul,
    String? deskripsi,
    List<String>? imagePaths,
    DateTime? createdAt,
  }) {
    return PortofolioModel(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      imagePaths: imagePaths ?? this.imagePaths,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

