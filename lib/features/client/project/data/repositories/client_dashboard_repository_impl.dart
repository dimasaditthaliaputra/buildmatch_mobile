import 'dart:convert';
import 'package:buildmatch_mobile/features/client/dashboard/data/datasources/client_dashboard_remote_data_source.dart';
import 'package:buildmatch_mobile/services/local_storage_service.dart';
import '../models/client_dashboard_model.dart';
import '../../../dashboard/domain/entities/client_dashboard_entity.dart';
import '../../../dashboard/domain/repositories/client_dashboard_repository.dart';

class ClientDashboardRepositoryImpl implements ClientDashboardRepository {
  final ClientDashboardRemoteDataSource remoteDataSource;
  final LocalStorageService localStorageService;

  ClientDashboardRepositoryImpl({
    required this.remoteDataSource,
    required this.localStorageService,
  });

  @override
  Future<ClientDashboardEntity> getDashboardData(String clientId) async {
    final result = await remoteDataSource.getDashboardData(clientId);
    try {
      if (result is ClientDashboardModel) {
        final jsonString = jsonEncode(result.toJson());
        await localStorageService.setString('cached_client_dashboard_$clientId', jsonString);
      }
    } catch (_) {}
    return result;
  }

  @override
  Future<ClientDashboardEntity?> getCachedDashboardData(String clientId) async {
    try {
      final cachedJson = localStorageService.getString('cached_client_dashboard_$clientId');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(cachedJson);
        return ClientDashboardModel.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }
}
