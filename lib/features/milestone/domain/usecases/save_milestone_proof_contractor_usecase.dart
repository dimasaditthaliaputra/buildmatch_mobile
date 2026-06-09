import '../repositories/milestone_contractor_repository.dart';

class SaveMilestoneProofContractorUseCase {
  final MilestoneContractorRepository repository;

  SaveMilestoneProofContractorUseCase(this.repository);

  Future<void> call({
    required String milestoneId,
    required List<String> evidencePhotos,
    required String reportNote,
    required double completionPercentage,
    double? latitude,
    double? longitude,
    String? uploadAddress,
  }) async {
    return repository.updateMilestoneProof(
      milestoneId,
      evidencePhotos,
      reportNote,
      completionPercentage,
      latitude: latitude,
      longitude: longitude,
      uploadAddress: uploadAddress,
    );
  }
}
