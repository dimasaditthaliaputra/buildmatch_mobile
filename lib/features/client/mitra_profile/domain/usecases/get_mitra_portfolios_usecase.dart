import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/portfolio_entity.dart';
import '../repositories/mitra_profile_repository.dart';

class GetMitraPortfoliosUseCase {
  final MitraProfileRepository repository;

  GetMitraPortfoliosUseCase(this.repository);

  Future<Either<Failure, List<PortfolioEntity>>> execute(String professionalId) {
    return repository.getPortfolios(professionalId);
  }
}
