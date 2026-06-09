import '../repositories/milestone_contractor_repository.dart';

class MarkMilestoneRevisionCompletedUseCase {
  final MilestoneContractorRepository repository;

  MarkMilestoneRevisionCompletedUseCase({required this.repository});

  Future<void> call(String revisionMilestoneId, String parentMilestoneId) {
    return repository.markMilestoneRevisionCompleted(revisionMilestoneId, parentMilestoneId);
  }
}
