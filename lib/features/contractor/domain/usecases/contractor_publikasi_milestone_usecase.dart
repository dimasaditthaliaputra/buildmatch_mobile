import '../entities/contractor_milestone_entity.dart';
import '../repositories/contractor_milestone_repository.dart';

class ContractorPublikasiMilestoneUseCase {
  final ContractorMilestoneRepository repository;
  ContractorPublikasiMilestoneUseCase(this.repository);

  Future<void> call({
    required String projectId,
    required double totalNilaiKontrak,
    required List<ContractorMilestoneEntity> milestones,
  }) {
    return repository.publikasiMilestone(
      projectId: projectId,
      totalNilaiKontrak: totalNilaiKontrak,
      milestones: milestones,
    );
  }
}
