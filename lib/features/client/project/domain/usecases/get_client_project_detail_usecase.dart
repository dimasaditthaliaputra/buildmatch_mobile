import '../entities/client_project_detail_entity.dart';
import '../repositories/client_project_repository.dart';

class GetClientProjectDetailUseCase {
  final ClientProjectRepository repository;

  GetClientProjectDetailUseCase({required this.repository});

  Future<ClientProjectDetailEntity> call(String projectId) {
    return repository.getProjectDetail(projectId);
  }
}
