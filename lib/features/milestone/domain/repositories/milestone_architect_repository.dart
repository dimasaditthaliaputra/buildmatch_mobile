import '../entities/milestone_entity.dart';

abstract class MilestoneArchitectRepository {
  Future<List<MilestoneEntity>> getMilestones({String? projectId});
  Future<void> updateMilestoneProof(
    String milestoneId,
    List<String> evidencePhotos,
    String reportNote,
    double completionPercentage,
  );
}
