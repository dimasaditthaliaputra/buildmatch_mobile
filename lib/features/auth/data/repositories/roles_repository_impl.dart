import 'package:buildmatch_mobile/core/error/failures.dart';
import 'package:buildmatch_mobile/features/auth/domain/entities/roles_entity.dart';
import 'package:buildmatch_mobile/features/auth/domain/repositories/roles_repository.dart';
import 'package:dartz/dartz.dart';
import '../datasources/roles_local_data_source.dart';

class RolesRepositoryImpl implements RolesRepository {
  final RolesLocalDataSource localDataSource;

  RolesRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, List<RolesEntity>>> getData() async {
    try {
      final roles = localDataSource.getOnboardingData();
      return Right(roles);
    } catch (e) {
      return const Left(ServerFailure('Terjadi kesalahan pada server'));
    }
  }
}