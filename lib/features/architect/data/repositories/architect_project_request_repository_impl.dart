import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/architect_project_request_entity.dart';
import '../../domain/repositories/architect_project_request_repository.dart';
import '../datasources/architect_project_request_remote_datasource.dart';

class ArchitectProjectRequestRepositoryImpl implements ArchitectProjectRequestRepository {
  final ArchitectProjectRequestRemoteDataSource remoteDataSource;

  ArchitectProjectRequestRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<ArchitectProjectRequestEntity>>> getArchitectProjectRequests() async {
    try {
      final remoteRequests = await remoteDataSource.getArchitectProjectRequests();
      return Right(remoteRequests);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}