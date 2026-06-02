import 'package:buildmatch_mobile/core/error/failures.dart';
import 'package:buildmatch_mobile/features/auth/domain/entities/roles_entity.dart';
import 'package:buildmatch_mobile/features/auth/domain/repositories/roles_repository.dart';
import 'package:dartz/dartz.dart';

class GetRolesDataUseCase {
  final RolesRepository repository;

  GetRolesDataUseCase(this.repository);

  Future<Either<Failure, List<RolesEntity>>> call() async {
    return await repository.getData();
  }
}