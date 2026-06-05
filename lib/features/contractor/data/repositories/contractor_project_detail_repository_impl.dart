import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contractor_project_detail_entity.dart';
import '../../domain/repositories/contractor_project_detail_repository.dart';
import '../datasources/contractor_project_detail_data_source.dart';

class ContractorProjectDetailRepositoryImpl implements ContractorProjectDetailRepository {
  final ContractorProjectDetailRemoteDataSource remoteDataSource;

  ContractorProjectDetailRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, ContractorProjectDetailEntity>> getProjectDetail(String id) async {
    try {
      final projectDetail = await remoteDataSource.getProjectDetail(id);
      return Right(projectDetail);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return const Left(ServerFailure('Gagal memuat detail proyek. Silakan coba lagi.'));
    }
  }
}
