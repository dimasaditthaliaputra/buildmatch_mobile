import 'package:equatable/equatable.dart';
import '../../domain/entities/portfolio_entity.dart';

abstract class PortfolioState extends Equatable {
  const PortfolioState();
  
  @override
  List<Object?> get props => [];
}

class PortfolioInitial extends PortfolioState {}

class PortfolioLoading extends PortfolioState {}

class PortfolioLoaded extends PortfolioState {
  final List<PortfolioEntity> portfolios;
  final bool hasReachedMax;

  const PortfolioLoaded({
    required this.portfolios,
    this.hasReachedMax = false,
  });

  PortfolioLoaded copyWith({
    List<PortfolioEntity>? portfolios,
    bool? hasReachedMax,
  }) {
    return PortfolioLoaded(
      portfolios: portfolios ?? this.portfolios,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
    );
  }

  @override
  List<Object?> get props => [portfolios, hasReachedMax];
}

class PortfolioError extends PortfolioState {
  final String message;

  const PortfolioError(this.message);

  @override
  List<Object?> get props => [message];
}

// State for Portfolio Detail Page
class PortfolioDetailLoading extends PortfolioState {}

class PortfolioDetailLoaded extends PortfolioState {
  final PortfolioEntity portfolio;

  const PortfolioDetailLoaded(this.portfolio);

  @override
  List<Object?> get props => [portfolio];
}

class PortfolioDetailError extends PortfolioState {
  final String message;

  const PortfolioDetailError(this.message);

  @override
  List<Object?> get props => [message];
}
