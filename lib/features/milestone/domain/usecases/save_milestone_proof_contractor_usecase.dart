import '../repositories/milestone_contractor_repository.dart';

class SaveMilestoneProofContractorUseCase {
  final MilestoneContractorRepository repository;

  SaveMilestoneProofContractorUseCase(this.repository);

  Future<void> call({
    required String milestoneId,
    required List<String> evidencePhotos,
    required String reportNote,
    required double completionPercentage,
  }) async {
    return repository.updateMilestoneProof(milestoneId, evidencePhotos, reportNote, completionPercentage);
  }
}
