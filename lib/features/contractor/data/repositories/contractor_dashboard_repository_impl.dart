import 'dart:convert';
import 'package:buildmatch_mobile/services/local_storage_service.dart';
import '../../domain/entities/contractor_dashboard_entity.dart';
import '../../domain/repositories/contractor_dashboard_repository.dart';
import '../datasources/contractor_dashboard_remote_datasource.dart';
import '../models/contractor_dashboard_model.dart';

class ContractorDashboardRepositoryImpl
    implements ContractorDashboardRepository {
  final ContractorDashboardRemoteDataSource remoteDataSource;
  final LocalStorageService localStorageService;

  ContractorDashboardRepositoryImpl({
    required this.remoteDataSource,
    required this.localStorageService,
  });

  @override
  Future<ContractorDashboardEntity> getDashboardData(
    String contractorId,
  ) async {
    final result = await remoteDataSource.getDashboardData(contractorId);
    try {
      if (result is ContractorDashboardModel) {
        final jsonString = jsonEncode(result.toJson());
        await localStorageService.setString('cached_contractor_dashboard_$contractorId', jsonString);
      }
    } catch (_) {}
    return result;
  }

  @override
  Future<ContractorDashboardEntity?> getCachedDashboardData(
    String contractorId,
  ) async {
    try {
      final cachedJson = localStorageService.getString('cached_contractor_dashboard_$contractorId');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(cachedJson);
        return ContractorDashboardModel.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }
}