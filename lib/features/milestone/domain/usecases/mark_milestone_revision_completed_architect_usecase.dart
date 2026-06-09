import '../repositories/milestone_architect_repository.dart';

class MarkMilestoneRevisionCompletedArchitectUseCase {
  final MilestoneArchitectRepository repository;

  MarkMilestoneRevisionCompletedArchitectUseCase({required this.repository});

  Future<void> call(String revisionMilestoneId, String parentMilestoneId) {
    return repository.markMilestoneRevisionCompletedArchitect(revisionMilestoneId, parentMilestoneId);
  }
}
