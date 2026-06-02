import '../../domain/entities/build_request_entity.dart';
import '../../domain/repositories/build_request_repository.dart';
import '../datasources/build_request_remote_datasource.dart';
import '../models/build_request_model.dart';

class BuildRequestRepositoryImpl implements BuildRequestRepository {
  final BuildRequestRemoteDataSource remoteDataSource;

  BuildRequestRepositoryImpl({required this.remoteDataSource});

  @override
  Future<void> submitBuildRequest(BuildRequestEntity entity) async {
    final model = BuildRequestModel(
      title: entity.title,
      budgetMin: entity.budgetMin,
      budgetMax: entity.budgetMax,
      referenceFileUrls: entity.referenceFileUrls,
      location: entity.location,
      buildingAreaM2: entity.buildingAreaM2,
      buildingHeight: entity.buildingHeight,
      startDate: entity.startDate,
      dealPrice: entity.dealPrice,
      description: entity.description,
    );
    await remoteDataSource.submitBuildRequest(model);
  }
}
