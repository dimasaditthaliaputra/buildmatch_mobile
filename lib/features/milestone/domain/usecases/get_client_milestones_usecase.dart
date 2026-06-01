import '../entities/client_milestone_entity.dart';
import '../repositories/client_milestone_repository.dart';

class GetClientMilestonesUseCase {
  final ClientMilestoneRepository repository;

  GetClientMilestonesUseCase(this.repository);

  Future<List<ClientMilestoneEntity>> call({required String projectId}) async {
    return await repository.getMilestonesByProject(projectId: projectId);
  }
}
