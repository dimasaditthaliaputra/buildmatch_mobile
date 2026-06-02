import '../entities/milestone_entity.dart';
import '../repositories/milestone_architect_repository.dart';

class GetArchitectMilestonesUseCase {
  final MilestoneArchitectRepository repository;

  GetArchitectMilestonesUseCase(this.repository);

  Future<List<MilestoneEntity>> call({String? projectId}) async {
    return await repository.getMilestones(projectId: projectId);
  }
}
