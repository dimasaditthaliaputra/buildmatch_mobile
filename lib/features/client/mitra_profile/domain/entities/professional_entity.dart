import 'package:equatable/equatable.dart';

class ProfessionalEntity extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String role; // e.g. "Arsitek", "Kontraktor"
  final String? avatarUrl;
  final double rating;
  final int completedProjects;
  final int experienceYears;
  final String location;
  final String bio;

  const ProfessionalEntity({
    required this.id,
    required this.userId,
    required this.name,
    required this.role,
    this.avatarUrl,
    required this.rating,
    required this.completedProjects,
    required this.experienceYears,
    required this.location,
    required this.bio,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        role,
        avatarUrl,
        rating,
        completedProjects,
        experienceYears,
        location,
        bio,
      ];
}
