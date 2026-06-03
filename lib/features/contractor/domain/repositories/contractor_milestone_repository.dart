import '../entities/contractor_milestone_entity.dart';

abstract class ContractorMilestoneRepository {
  Future<List<ContractorMilestoneEntity>> getSystemMilestones(double totalNilaiKontrak);
  Future<void> publikasiMilestone({
    required String projectId,
    required double totalNilaiKontrak,
    required List<ContractorMilestoneEntity> milestones,
  });
}
