import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/form_rating_entity.dart';
import '../repositories/form_rating_repository.dart';

class SubmitFormRating {
  final FormRatingRepository repository;

  SubmitFormRating(this.repository);

  Future<Either<Failure, FormRatingEntity>> execute(FormRatingEntity rating) async {
    return await repository.submitRating(rating);
  }
}
