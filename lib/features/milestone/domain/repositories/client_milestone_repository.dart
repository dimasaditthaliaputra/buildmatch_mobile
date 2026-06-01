import '../entities/client_milestone_entity.dart';

abstract class ClientMilestoneRepository {
  Future<List<ClientMilestoneEntity>> getMilestonesByProject({
    required String projectId,
  });
}
