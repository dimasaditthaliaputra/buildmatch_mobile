import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/mitra_review_entity.dart';
import '../repositories/mitra_profile_repository.dart';

class GetMitraReviewsUseCase {
  final MitraProfileRepository repository;

  GetMitraReviewsUseCase(this.repository);

  Future<Either<Failure, List<MitraReviewEntity>>> execute(String professionalId) {
    return repository.getReviews(professionalId);
  }
}
