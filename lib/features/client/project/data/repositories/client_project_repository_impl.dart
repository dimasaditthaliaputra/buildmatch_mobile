import '../../domain/entities/client_project_entity.dart';
import '../../domain/entities/client_project_detail_entity.dart';
import '../../domain/repositories/client_project_repository.dart';
import '../datasources/client_project_remote_data_source.dart';

class ClientProjectRepositoryImpl implements ClientProjectRepository {
  final ClientProjectRemoteDataSource remoteDataSource;

  ClientProjectRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<ClientProjectEntity>> getPenawaranProjects(
      String clientId) async {
    return await remoteDataSource.getPenawaranProjects(clientId);
  }

  @override
  Future<List<ClientProjectEntity>> getAllProjects(String clientId) async {
    return await remoteDataSource.getAllProjects(clientId);
  }

  @override
  Future<ClientProjectDetailEntity> getProjectDetail(String projectId) async {
    return await remoteDataSource.getProjectDetail(projectId);
  }
}
