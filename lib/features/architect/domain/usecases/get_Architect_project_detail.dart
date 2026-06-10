import '../entities/architect_project_detail_entity.dart';
import '../repositories/architect_project_detail_repository.dart';

class GetArchitectProjectDetail {
  final ArchitectProjectDetailRepository repository;

  GetArchitectProjectDetail(this.repository);

  Future<ArchitectProjectDetailEntity> execute(String id) {
    return repository.getProjectDetail(id);
  }
}
