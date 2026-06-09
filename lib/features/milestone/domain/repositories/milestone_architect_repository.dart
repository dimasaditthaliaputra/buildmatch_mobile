import '../entities/milestone_entity.dart';

abstract class MilestoneArchitectRepository {
  Future<List<MilestoneEntity>> getMilestones({String? projectId});
  Future<void> updateMilestoneProof(
    String milestoneId,
    List<String> evidencePhotos,
    String reportNote,
    double completionPercentage, {
    double? latitude,
    double? longitude,
    String? uploadAddress,
  });
  Future<void> markMilestoneRevisionCompletedArchitect(String revisionMilestoneId, String parentMilestoneId);
  Future<void> markProgressRevisionCompletedArchitect(String revisionProgressId, String parentProgressId);
}
