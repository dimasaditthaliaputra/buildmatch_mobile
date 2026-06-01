import 'package:equatable/equatable.dart';

abstract class PortfolioEvent extends Equatable {
  const PortfolioEvent();
  
  @override
  List<Object?> get props => [];
}

class LoadPortfolios extends PortfolioEvent {
  final String professionalId;
  final bool isRefresh;

  const LoadPortfolios({
    required this.professionalId,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [professionalId, isRefresh];
}

class LoadMorePortfolios extends PortfolioEvent {
  final String professionalId;

  const LoadMorePortfolios(this.professionalId);

  @override
  List<Object?> get props => [professionalId];
}

class LoadPortfolioDetail extends PortfolioEvent {
  final String portfolioId;

  const LoadPortfolioDetail(this.portfolioId);

  @override
  List<Object?> get props => [portfolioId];
}
