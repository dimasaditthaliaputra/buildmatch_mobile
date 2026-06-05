import '../../domain/entities/architect_milestone_entity.dart';
import '../../domain/repositories/architect_milestone_repository.dart';
import '../datasources/architect_milestone_remote_data_source.dart';

class ArchitectMilestoneRepositoryImpl implements ArchitectMilestoneRepository {
  final ArchitectMilestoneRemoteDataSource remoteDataSource;

  ArchitectMilestoneRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<List<ArchitectMilestoneEntity>> getSystemMilestones(
      double totalNilaiKontrak) async {
    return remoteDataSource.getSystemMilestones(totalNilaiKontrak);
  }

  @override
  Future<void> publikasiMilestone({
    required String projectId,
    required List<ArchitectMilestoneEntity> milestones,
  }) async {
    await remoteDataSource.publishMilestones(
      projectId: projectId,
      milestones: milestones,
    );
  }
}
