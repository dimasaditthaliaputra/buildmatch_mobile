import 'package:equatable/equatable.dart';
import '../../domain/entities/professional_entity.dart';
import '../../domain/entities/portfolio_entity.dart';
import '../../domain/entities/mitra_review_entity.dart';

abstract class MitraProfileState extends Equatable {
  const MitraProfileState();
  
  @override
  List<Object?> get props => [];
}

class MitraProfileInitial extends MitraProfileState {}

class MitraProfileLoading extends MitraProfileState {}

class MitraProfileLoaded extends MitraProfileState {
  final ProfessionalEntity profile;
  final List<PortfolioEntity> portfolios;
  final List<MitraReviewEntity> reviews;

  const MitraProfileLoaded({
    required this.profile,
    required this.portfolios,
    required this.reviews,
  });

  @override
  List<Object?> get props => [profile, portfolios, reviews];
}

class MitraBidChoosing extends MitraProfileState {
  final ProfessionalEntity profile;
  final List<PortfolioEntity> portfolios;
  final List<MitraReviewEntity> reviews;

  const MitraBidChoosing({
    required this.profile,
    required this.portfolios,
    required this.reviews,
  });

  @override
  List<Object?> get props => [profile, portfolios, reviews];
}

class MitraBidAccepted extends MitraProfileState {}

class MitraProfileError extends MitraProfileState {
  final String message;

  const MitraProfileError(this.message);

  @override
  List<Object?> get props => [message];
}
