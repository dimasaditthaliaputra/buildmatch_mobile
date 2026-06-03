import '../models/architect_dashboard_model.dart';
import '../../../../../services/supabase_service.dart';

abstract class ArchitectDashboardRemoteDataSource {
  Future<ArchitectDashboardModel> getDashboardData(String architectId);
}

class ArchitectDashboardRemoteDataSourceImpl
    implements ArchitectDashboardRemoteDataSource {
  @override
  Future<ArchitectDashboardModel> getDashboardData(String architectId) async {
    final client = SupabaseService.client;

    if (architectId == 'current_user') {
      final user = client.auth.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }
      architectId = user.id;
    }

    final userResponse = await client
        .from('users')
        .select()
        .eq('id', architectId)
        .maybeSingle();

    if (userResponse == null) {
      throw Exception('Architect not found');
    }

    final name =
        userResponse['full_name'] ?? userResponse['username'] ?? 'Architect';
    final avatarUrl = userResponse['avatar_url'];

    final projectsResponse = await client
        .from('projects')
        .select()
        .eq('architect_id', architectId)
        .order('created_at', ascending: false);

    final List<dynamic> projectsData = projectsResponse;

    int totalProjects = projectsData.length;
    int activeProjectsCount = 0;
    int doneProjectsCount = 0;
    int pendingProjectsCount = 0;

    List<Map<String, dynamic>> activeProjectsList = [];

    for (var p in projectsData) {
      final status = p['status'] ?? '';
      if (status == 'ongoing' || status == 'active' || status == 'in_progress') {
        activeProjectsCount++;
        if (activeProjectsList.isEmpty) {
          activeProjectsList.add({
            'id': p['id'],
            'name': p['title'] ?? 'Unknown Project',
            'location': p['location'] ?? 'Unknown Location',
            'phase': 'Tahap Desain',
            'progress_percent': 0.0,
            'status': 'AKTIF',
            'target_date': p['deadline'],
            'start_date': p['start_date'],
            'image_url': p['thumbnail_url'],
          });
        }
      } else if (status == 'completed' || status == 'done') {
        doneProjectsCount++;
      } else {
        pendingProjectsCount++;
      }
    }

    final listingsResponse = await client
        .from('projects')
        .select()
        .isFilter('architect_id', null)
        .eq('category', 'design_request')
        .order('created_at', ascending: false)
        .limit(2);

    final List<dynamic> listingsData = listingsResponse;
    List<Map<String, dynamic>> projectListingsList = [];

    for (var p in listingsData) {
      projectListingsList.add({
        'id': p['id'],
        'name': p['title'] ?? 'Unknown',
        'location': p['location'] ?? 'Unknown Location',
        'min_price': p['budget_min'] ?? 0,
        'max_price': p['budget_max'] ?? 0,
        'building_area': p['building_area_m2'] ?? 0,
        'is_new': true,
      });
    }

    // Default mock financial data
    final financialChartData = [
      {'month': 'JAN', 'income': 20000000, 'expense': 15000000},
      {'month': 'FEB', 'income': 25000000, 'expense': 18000000},
      {'month': 'MAR', 'income': 30000000, 'expense': 22000000},
      {'month': 'APR', 'income': 28000000, 'expense': 20000000},
      {'month': 'MEI', 'income': 35000000, 'expense': 25000000},
      {'month': 'JUN', 'income': 40000000, 'expense': 30000000},
      {'month': 'JUL', 'income': 38000000, 'expense': 28000000},
    ];

    final dashboard = ArchitectDashboardModel.fromJson({
      'architect_name': name,
      'architect_role': 'Arsitek',
      'avatar_url': avatarUrl,
      'financial_summary': {
        'total_income': 54000000,
        'disbursed': 30000000,
        'not_disbursed': 24000000,
        'disbursed_transactions': 8,
        'pending_transactions': 3,
        'disbursed_count': 8,
        'not_disbursed_count': 3,
        'period': 'Tahun 2024',
      },
      'active_projects': activeProjectsList,
      'project_listings': projectListingsList,
      'financial_chart_data': financialChartData,
      'project_stats': {
        'total': totalProjects,
        'active': activeProjectsCount,
        'done': doneProjectsCount,
        'pending': pendingProjectsCount,
        'average_rating': 4.9,
      },
    });

    return dashboard;
  }
}