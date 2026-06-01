import '../../domain/entities/professional_entity.dart';

class ProfessionalModel extends ProfessionalEntity {
  const ProfessionalModel({
    required super.id,
    required super.userId,
    required super.name,
    required super.role,
    super.avatarUrl,
    required super.rating,
    required super.completedProjects,
    required super.experienceYears,
    required super.location,
    required super.bio,
  });

  factory ProfessionalModel.fromJson(Map<String, dynamic> json) {
    return ProfessionalModel(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      name: json['name'] as String? ?? 'Pengguna',
      role: json['role'] as String? ?? 'Arsitek',
      avatarUrl: json['avatar_url'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      completedProjects: (json['completed_projects'] as num?)?.toInt() ?? 0,
      experienceYears: (json['experience_years'] as num?)?.toInt() ?? 0,
      location: json['location'] as String? ?? 'Tidak ada lokasi',
      bio: json['bio'] as String? ?? '-',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'role': role,
      'avatar_url': avatarUrl,
      'rating': rating,
      'completed_projects': completedProjects,
      'experience_years': experienceYears,
      'location': location,
      'bio': bio,
    };
  }
}
