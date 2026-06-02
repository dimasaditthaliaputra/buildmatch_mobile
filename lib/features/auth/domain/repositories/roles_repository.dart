import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/roles_entity.dart';

abstract class RolesRepository {
  Future<Either<Failure, List<RolesEntity>>> getData();
}