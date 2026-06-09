import '../../domain/entities/milestone_entity.dart';
import '../../domain/repositories/milestone_architect_repository.dart';
import '../datasources/milestone_architect_remote_data_source.dart';

class MilestoneArchitectRepositoryImpl implements MilestoneArchitectRepository {
  final MilestoneArchitectRemoteDataSource remoteDataSource;

  MilestoneArchitectRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<MilestoneEntity>> getMilestones({String? projectId}) async {
    try {
      final milestoneModels = await remoteDataSource.getMilestones(projectId: projectId);
      // Since MilestoneModel extends MilestoneEntity, we can just return it as List<MilestoneEntity>
      return milestoneModels;
    } catch (e) {
      throw Exception('Gagal mendapatkan data milestone: $e');
    }
  }

  @override
  Future<void> updateMilestoneProof(
    String milestoneId,
    List<String> evidencePhotos,
    String reportNote,
    double completionPercentage, {
    double? latitude,
    double? longitude,
    String? uploadAddress,
  }) async {
    return remoteDataSource.updateMilestoneProof(
      milestoneId,
      evidencePhotos,
      reportNote,
      completionPercentage,
      latitude: latitude,
      longitude: longitude,
      uploadAddress: uploadAddress,
    );
  }

  @override
  Future<void> markMilestoneRevisionCompletedArchitect(String revisionMilestoneId, String parentMilestoneId) async {
    return remoteDataSource.markMilestoneRevisionCompletedArchitect(revisionMilestoneId, parentMilestoneId);
  }

  @override
  Future<void> markProgressRevisionCompletedArchitect(String revisionProgressId, String parentProgressId) async {
    return remoteDataSource.markProgressRevisionCompletedArchitect(revisionProgressId, parentProgressId);
  }
}
