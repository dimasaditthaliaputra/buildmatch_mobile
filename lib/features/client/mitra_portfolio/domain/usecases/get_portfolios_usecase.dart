import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/portfolio_entity.dart';
import '../repositories/portfolio_repository.dart';

class GetPortfoliosUseCase {
  final PortfolioRepository repository;

  GetPortfoliosUseCase(this.repository);

  Future<Either<Failure, List<PortfolioEntity>>> execute(
    String professionalId, {
    required int limit,
    required int offset,
  }) {
    return repository.getPortfolios(professionalId, limit: limit, offset: offset);
  }
}
