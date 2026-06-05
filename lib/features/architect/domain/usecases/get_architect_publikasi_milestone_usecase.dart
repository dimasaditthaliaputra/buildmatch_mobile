import '../entities/architect_milestone_entity.dart';
import '../repositories/architect_milestone_repository.dart';

class ArchitectPublikasiMilestoneParams {
  final String projectId;
  final List<ArchitectMilestoneEntity> milestones;

  const ArchitectPublikasiMilestoneParams({
    required this.projectId,
    required this.milestones,
  });
}

class ArchitectPublikasiMilestoneUseCase {
  final ArchitectMilestoneRepository repository;
  ArchitectPublikasiMilestoneUseCase(this.repository);

  Future<void> call(ArchitectPublikasiMilestoneParams params) {
    return repository.publikasiMilestone(
      projectId: params.projectId,
      milestones: params.milestones,
    );
  }
}
