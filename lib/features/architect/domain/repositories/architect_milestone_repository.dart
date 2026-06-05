import '../entities/architect_milestone_entity.dart';

abstract class ArchitectMilestoneRepository {
  Future<List<ArchitectMilestoneEntity>> getSystemMilestones(double totalNilaiKontrak);
  Future<void> publikasiMilestone({
    required String projectId,
    required List<ArchitectMilestoneEntity> milestones,
  });
}
