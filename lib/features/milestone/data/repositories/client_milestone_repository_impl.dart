import '../../domain/entities/client_milestone_entity.dart';
import '../../domain/repositories/client_milestone_repository.dart';
import '../datasources/client_milestone_remote_data_source.dart';

class ClientMilestoneRepositoryImpl implements ClientMilestoneRepository {
  final ClientMilestoneRemoteDataSource remoteDataSource;

  ClientMilestoneRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<ClientMilestoneEntity>> getMilestonesByProject({
    required String projectId,
  }) async {
    return await remoteDataSource.getMilestonesByProject(
      projectId: projectId,
    );
  }
}
