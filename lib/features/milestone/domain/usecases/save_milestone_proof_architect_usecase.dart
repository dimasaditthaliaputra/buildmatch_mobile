import '../repositories/milestone_architect_repository.dart';

class SaveMilestoneProofArchitectUseCase {
  final MilestoneArchitectRepository repository;

  SaveMilestoneProofArchitectUseCase(this.repository);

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
