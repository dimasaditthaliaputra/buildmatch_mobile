import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/form_rating_entity.dart';

abstract class FormRatingRepository {
  Future<Either<Failure, FormRatingEntity>> submitRating(FormRatingEntity rating);
}
