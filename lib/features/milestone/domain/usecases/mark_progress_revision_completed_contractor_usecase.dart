import '../repositories/milestone_contractor_repository.dart';

class MarkProgressRevisionCompletedUseCase {
  final MilestoneContractorRepository repository;

  MarkProgressRevisionCompletedUseCase({required this.repository});

  Future<void> call(String revisionProgressId, String parentProgressId) {
    return repository.markProgressRevisionCompleted(revisionProgressId, parentProgressId);
  }
}
