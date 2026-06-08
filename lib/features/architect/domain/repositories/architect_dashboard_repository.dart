import '../entities/architect_dashboard_entity.dart';

abstract class ArchitectDashboardRepository {
  Future<ArchitectDashboardEntity> getDashboardData(String architectId);
  Future<ArchitectDashboardEntity?> getCachedDashboardData(String architectId);
}