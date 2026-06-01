import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/portfolio_entity.dart';

abstract class PortfolioRepository {
  Future<Either<Failure, List<PortfolioEntity>>> getPortfolios(
    String professionalId, {
    required int limit,
    required int offset,
  });

  Future<Either<Failure, PortfolioEntity>> getPortfolioDetail(String portfolioId);
}
