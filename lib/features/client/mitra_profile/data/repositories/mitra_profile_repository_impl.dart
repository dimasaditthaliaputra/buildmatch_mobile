import 'package:dartz/dartz.dart';
import '../../../../../core/error/exceptions.dart';
import '../../../../../core/error/failures.dart';
import '../../domain/entities/professional_entity.dart';
import '../../domain/entities/portfolio_entity.dart';
import '../../domain/entities/mitra_review_entity.dart';
import '../../domain/repositories/mitra_profile_repository.dart';
import '../datasources/mitra_profile_remote_data_source.dart';

class MitraProfileRepositoryImpl implements MitraProfileRepository {
  final MitraProfileRemoteDataSource remoteDataSource;

  MitraProfileRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, ProfessionalEntity>> getProfessionalDetail(String professionalId) async {
    try {
      final result = await remoteDataSource.getProfessionalDetail(professionalId);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PortfolioEntity>>> getPortfolios(String professionalId) async {
    try {
      final result = await remoteDataSource.getPortfolios(professionalId);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<MitraReviewEntity>>> getReviews(String professionalId) async {
    try {
      final result = await remoteDataSource.getReviews(professionalId);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
