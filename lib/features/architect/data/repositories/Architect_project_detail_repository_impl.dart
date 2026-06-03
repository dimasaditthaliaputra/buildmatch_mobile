import '../../domain/entities/Architect_project_detail_entity.dart';
import '../../domain/repositories/Architect_project_detail_repository.dart';
import '../datasources/architect_project_detail_remote_data_source.dart';

class ArchitectProjectDetailRepositoryImpl
    implements ArchitectProjectDetailRepository {
  final ArchitectProjectDetailRemoteDataSource remoteDataSource;

  ArchitectProjectDetailRepositoryImpl(this.remoteDataSource);

  @override
  Future<ArchitectProjectDetailEntity> getProjectDetail(String id) async {
    return await remoteDataSource.getProjectDetail(id);
  }
}
