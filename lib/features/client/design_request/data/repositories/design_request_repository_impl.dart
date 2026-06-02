import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../../domain/entities/design_request_entity.dart';
import '../../domain/repositories/design_request_repository.dart';
import '../datasources/design_request_remote_datasource.dart';
import '../models/design_request_model.dart';

class DesignRequestRepositoryImpl implements DesignRequestRepository {
  final DesignRequestRemoteDataSource remoteDataSource;

  DesignRequestRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, void>> submitDesignRequest(DesignRequestEntity request) async {
    try {
      final model = DesignRequestModel(
        title: request.title,
        description: request.description,
        buildingAreaM2: request.buildingAreaM2,
        buildingHeight: request.buildingHeight,
        deadline: request.deadline,
        location: request.location,
        budgetMin: request.budgetMin,
        budgetMax: request.budgetMax,
        referenceFileUrls: request.referenceFileUrls,
      );
      await remoteDataSource.submitDesignRequest(model);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
