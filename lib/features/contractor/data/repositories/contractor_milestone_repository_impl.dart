import '../../domain/entities/contractor_milestone_entity.dart';
import '../../domain/repositories/contractor_milestone_repository.dart';
import '../datasources/contractor_milestone_remote_data_source.dart';

class ContractorMilestoneRepositoryImpl
    implements ContractorMilestoneRepository {
  final ContractorMilestoneRemoteDataSource remoteDataSource;

  ContractorMilestoneRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<List<ContractorMilestoneEntity>> getSystemMilestones(
    double totalNilaiKontrak,
  ) async {
    return remoteDataSource.getSystemMilestones(totalNilaiKontrak);
  }

  @override
  Future<void> publikasiMilestone({
    required String projectId,
    required double totalNilaiKontrak,
    required List<ContractorMilestoneEntity> milestones,
  }) async {
    await remoteDataSource.publikasiMilestone(
      projectId: projectId,
      totalNilaiKontrak: totalNilaiKontrak,
      milestones: milestones,
    );
  }
}
