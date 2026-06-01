import 'package:equatable/equatable.dart';

class MitraReviewEntity extends Equatable {
  final String id;
  final String reviewerName;
  final String? reviewerAvatar;
  final double rating;
  final String text;

  const MitraReviewEntity({
    required this.id,
    required this.reviewerName,
    this.reviewerAvatar,
    required this.rating,
    required this.text,
  });

  @override
  List<Object?> get props => [id, reviewerName, reviewerAvatar, rating, text];
}
