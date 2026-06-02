import 'package:buildmatch_mobile/features/client/dashboard/data/datasources/client_dashboard_remote_data_source.dart';

import '../../../dashboard/domain/entities/client_dashboard_entity.dart';
import '../../../dashboard/domain/repositories/client_dashboard_repository.dart';

class ClientDashboardRepositoryImpl implements ClientDashboardRepository {
  final ClientDashboardRemoteDataSource remoteDataSource;

  ClientDashboardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<ClientDashboardEntity> getDashboardData(String clientId) async {
    return await remoteDataSource.getDashboardData(clientId);
  }
}
