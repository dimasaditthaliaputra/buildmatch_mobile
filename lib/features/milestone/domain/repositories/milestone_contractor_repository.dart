import '../entities/milestone_entity.dart';

abstract class MilestoneContractorRepository {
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
  Future<void> markMilestoneRevisionCompleted(String revisionMilestoneId, String parentMilestoneId);
  Future<void> markProgressRevisionCompleted(String revisionProgressId, String parentProgressId);
}
