import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contractor_project_request_entity.dart';
import '../../domain/repositories/contractor_project_request_repository.dart';
import '../datasources/contractor_project_request_remote_datasource.dart';

class ContractorProjectRequestRepositoryImpl implements ContractorProjectRequestRepository {
  final ContractorProjectRequestRemoteDataSource remoteDataSource;

  ContractorProjectRequestRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<Either<Failure, List<ContractorProjectRequestEntity>>> getContractorProjectRequests() async {
    try {
      final remoteData = await remoteDataSource.getContractorProjectRequests();
      return Right(remoteData);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return const Left(ServerFailure('Gagal memuat penawaran proyek. Silakan coba lagi.'));
    }
  }
}