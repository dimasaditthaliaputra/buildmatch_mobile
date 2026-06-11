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
        .select('*, milestones(*)')
        .eq('architect_id', architectId)
        .order('updated_at', ascending: false);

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
          final milestoneList = List<Map<String, dynamic>>.from(p['milestones'] ?? []);
          double progressPercent = 0.0;
          String phase = 'Tahap Desain';

          if (milestoneList.isNotEmpty) {
            final totalMilestones = milestoneList.length;
            final completedMilestones = milestoneList.where((m) {
              final status = (m['status'] as String? ?? '').toLowerCase();
              return status == 'completed' || status == 'selesai';
            }).length;
            progressPercent = completedMilestones / totalMilestones;

            // Sort milestones to find active one
            milestoneList.sort((a, b) {
              final aDate = a['due_date'] ?? a['created_at'] ?? '';
              final bDate = b['due_date'] ?? b['created_at'] ?? '';
              return aDate.compareTo(bDate);
            });

            final activeMilestone = milestoneList.firstWhere(
              (m) {
                final status = (m['status'] as String? ?? '').toLowerCase();
                return status != 'completed' && status != 'selesai';
              },
              orElse: () => milestoneList.last,
            );
            phase = activeMilestone['title'] ?? 'Tahap Desain';
          }

          final title = p['title'] as String? ?? 'Tanpa Judul';
          final desc = p['description'] as String? ?? '';
          final categoryStr = p['category'] as String?;

          String category = 'RESIDENSIAL';
          if (categoryStr != null) {
            final catLower = categoryStr.toLowerCase();
            if (catLower == 'komersial') category = 'KOMERSIAL';
            if (catLower == 'residensial') category = 'RESIDENSIAL';
          } else {
            final searchStr = '$title $desc'.toLowerCase();
            if (searchStr.contains('komersial') || searchStr.contains('kantor') || searchStr.contains('ruko')) {
              category = 'KOMERSIAL';
            }
          }

          String fallbackImage = 'assets/images/desain_request.jpg';
          if (category == 'KOMERSIAL') {
            fallbackImage = 'assets/images/desain_request_komersial.jpg';
          } else if (category == 'RESIDENSIAL') {
            fallbackImage = 'assets/images/desain_request_residensial.jpg';
          }

          final dbImageUrl = p['image_url'] as String? ?? '';
          final imageUrl = dbImageUrl.isNotEmpty ? dbImageUrl : fallbackImage;

          activeProjectsList.add({
            'id': p['id'],
            'name': title,
            'location': p['location'] ?? 'Unknown Location',
            'phase': phase,
            'progress_percent': progressPercent,
            'status': 'AKTIF',
            'target_date': p['deadline'],
            'start_date': p['start_date'],
            'image_url': imageUrl,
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

    final payoutsResponse = await client
        .from('payouts')
        .select()
        .eq('recipient_id', architectId);
    final List<dynamic> payoutsData = payoutsResponse;

    double disbursed = 0.0;
    double notDisbursed = 0.0;
    int disbursedCount = 0;
    int notDisbursedCount = 0;

    for (var p in payoutsData) {
      final amount = (p['amount'] as num? ?? 0.0).toDouble();
      final status = (p['status'] as String? ?? 'pending').toLowerCase();
      if (status == 'processed') {
        disbursed += amount;
        disbursedCount++;
      } else if (status == 'pending') {
        notDisbursed += amount;
        notDisbursedCount++;
      }
    }
    final totalIncome = disbursed + notDisbursed;

    final now = DateTime.now();
    final List<Map<String, dynamic>> financialChartData = [];
    final monthNames = ['JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES'];

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final monthStr = monthNames[date.month - 1];

      double monthlyIncome = 0;
      for (var p in payoutsData) {
        final status = (p['status'] as String? ?? 'pending').toLowerCase();
        if (status == 'processed') {
          final createdAtStr = p['created_at'] as String? ?? '';
          final createdAt = DateTime.tryParse(createdAtStr);
          if (createdAt != null && createdAt.year == date.year && createdAt.month == date.month) {
            monthlyIncome += (p['amount'] as num? ?? 0.0).toDouble();
          }
        }
      }

      financialChartData.add({
        'month': monthStr,
        'income': monthlyIncome,
        'expense': monthlyIncome * 0.1,
      });
    }

    final dashboard = ArchitectDashboardModel.fromJson({
      'architect_name': name,
      'architect_role': 'Arsitek',
      'avatar_url': avatarUrl,
      'financial_summary': {
        'total_income': totalIncome,
        'disbursed': disbursed,
        'not_disbursed': notDisbursed,
        'disbursed_transactions': disbursedCount,
        'pending_transactions': notDisbursedCount,
        'disbursed_count': disbursedCount,
        'not_disbursed_count': notDisbursedCount,
        'period': 'Tahun ${now.year}',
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