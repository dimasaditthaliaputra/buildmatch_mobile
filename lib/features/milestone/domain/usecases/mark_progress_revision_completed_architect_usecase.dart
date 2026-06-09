import '../repositories/milestone_architect_repository.dart';

class MarkProgressRevisionCompletedArchitectUseCase {
  final MilestoneArchitectRepository repository;

  MarkProgressRevisionCompletedArchitectUseCase({required this.repository});

  Future<void> call(String revisionProgressId, String parentProgressId) {
    return repository.markProgressRevisionCompletedArchitect(revisionProgressId, parentProgressId);
  }
}
