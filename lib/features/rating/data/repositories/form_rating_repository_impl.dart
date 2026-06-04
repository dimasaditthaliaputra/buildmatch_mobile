import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/form_rating_entity.dart';
import '../../domain/repositories/form_rating_repository.dart';
import '../datasources/form_rating_remote_data_source.dart';
import '../models/form_rating_model.dart';

class FormRatingRepositoryImpl implements FormRatingRepository {
  final FormRatingRemoteDataSource remoteDataSource;

  FormRatingRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, FormRatingEntity>> submitRating(FormRatingEntity rating) async {
    try {
      final model = FormRatingModel.fromEntity(rating);
      final result = await remoteDataSource.saveRating(model);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return const Left(ServerFailure('Gagal mengirimkan rating ke server.'));
    }
  }
}
