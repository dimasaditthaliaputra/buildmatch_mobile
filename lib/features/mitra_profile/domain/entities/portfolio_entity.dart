import 'package:equatable/equatable.dart';

class PortfolioEntity extends Equatable {
  final String id;
  final String professionalId;
  final String title;
  final String description;
  final String? imageUrl;
  final DateTime createdAt;

  const PortfolioEntity({
    required this.id,
    required this.professionalId,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        professionalId,
        title,
        description,
        imageUrl,
        createdAt,
      ];
}
