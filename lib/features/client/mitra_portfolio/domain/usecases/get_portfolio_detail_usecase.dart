import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/portfolio_entity.dart';
import '../repositories/portfolio_repository.dart';

class GetPortfolioDetailUseCase {
  final PortfolioRepository repository;

  GetPortfolioDetailUseCase(this.repository);

  Future<Either<Failure, PortfolioEntity>> execute(String portfolioId) {
    return repository.getPortfolioDetail(portfolioId);
  }
}
