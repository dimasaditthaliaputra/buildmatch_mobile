import '../entities/architect_project_detail_entity.dart';

abstract class ArchitectProjectDetailRepository {
  Future<ArchitectProjectDetailEntity> getProjectDetail(String id);
}
