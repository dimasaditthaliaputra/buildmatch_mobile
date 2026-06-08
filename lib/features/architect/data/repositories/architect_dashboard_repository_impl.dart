import 'dart:convert';
import 'package:buildmatch_mobile/services/local_storage_service.dart';
import '../../domain/entities/architect_dashboard_entity.dart';
import '../../domain/repositories/architect_dashboard_repository.dart';
import '../datasources/architect_dashboard_remote_datasource.dart';
import '../models/architect_dashboard_model.dart';

class ArchitectDashboardRepositoryImpl
    implements ArchitectDashboardRepository {
  final ArchitectDashboardRemoteDataSource remoteDataSource;
  final LocalStorageService localStorageService;

  ArchitectDashboardRepositoryImpl({
    required this.remoteDataSource,
    required this.localStorageService,
  });

  @override
  Future<ArchitectDashboardEntity> getDashboardData(
    String architectId,
  ) async {
    final result = await remoteDataSource.getDashboardData(architectId);
    try {
      if (result is ArchitectDashboardModel) {
        final jsonString = jsonEncode(result.toJson());
        await localStorageService.setString('cached_architect_dashboard_$architectId', jsonString);
      }
    } catch (_) {}
    return result;
  }

  @override
  Future<ArchitectDashboardEntity?> getCachedDashboardData(
    String architectId,
  ) async {
    try {
      final cachedJson = localStorageService.getString('cached_architect_dashboard_$architectId');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(cachedJson);
        return ArchitectDashboardModel.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }
}