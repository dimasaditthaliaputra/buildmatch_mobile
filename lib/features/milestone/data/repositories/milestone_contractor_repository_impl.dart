import '../../domain/entities/milestone_entity.dart';
import '../../domain/repositories/milestone_contractor_repository.dart';
import '../datasources/milestone_contractor_remote_data_source.dart';

class MilestoneContractorRepositoryImpl implements MilestoneContractorRepository {
  final MilestoneContractorRemoteDataSource remoteDataSource;

  MilestoneContractorRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<MilestoneEntity>> getMilestones({String? projectId}) async {
    try {
      final milestoneModels = await remoteDataSource.getMilestones(projectId: projectId);
      return milestoneModels;
    } catch (e) {
      throw Exception('Gagal memuat milestone. Silakan coba lagi.');
    }
  }

  @override
  Future<void> updateMilestoneProof(
    String milestoneId,
    List<String> evidencePhotos,
    String reportNote,
    double completionPercentage,
  ) async {
    return remoteDataSource.updateMilestoneProof(milestoneId, evidencePhotos, reportNote, completionPercentage);
  }
}
