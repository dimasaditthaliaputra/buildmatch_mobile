import '../entities/milestone_entity.dart';

abstract class MilestoneArchitectRepository {
  Future<List<MilestoneEntity>> getMilestones({String? projectId});
}
