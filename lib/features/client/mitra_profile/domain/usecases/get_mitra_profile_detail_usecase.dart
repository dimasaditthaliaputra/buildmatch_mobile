import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/professional_entity.dart';
import '../repositories/mitra_profile_repository.dart';

class GetMitraProfileDetailUseCase {
  final MitraProfileRepository repository;

  GetMitraProfileDetailUseCase(this.repository);

  Future<Either<Failure, ProfessionalEntity>> execute(String professionalId) {
    return repository.getProfessionalDetail(professionalId);
  }
}
