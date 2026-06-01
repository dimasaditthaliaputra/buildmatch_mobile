import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/professional_entity.dart';
import '../entities/portfolio_entity.dart';
import '../entities/mitra_review_entity.dart';

abstract class MitraProfileRepository {
  Future<Either<Failure, ProfessionalEntity>> getProfessionalDetail(String professionalId);
  Future<Either<Failure, List<PortfolioEntity>>> getPortfolios(String professionalId);
  Future<Either<Failure, List<MitraReviewEntity>>> getReviews(String professionalId);
}
