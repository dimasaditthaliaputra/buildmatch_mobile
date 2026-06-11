import 'package:equatable/equatable.dart';

class PortfolioEntity extends Equatable {
  final String id;
  final String professionalId;
  final String title;
  final String description;
  final List<String> imagePaths;
  final DateTime createdAt;

  const PortfolioEntity({
    required this.id,
    required this.professionalId,
    required this.title,
    required this.description,
    required this.imagePaths,
    required this.createdAt,
  });

  String? get imageUrl => imagePaths.isNotEmpty ? imagePaths.first : null;

  @override
  List<Object?> get props => [
        id,
        professionalId,
        title,
        description,
        imagePaths,
        createdAt,
      ];
}
