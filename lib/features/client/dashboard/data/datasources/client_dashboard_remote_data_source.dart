import 'package:buildmatch_mobile/core/utils/snackbar_utils.dart';
import 'package:buildmatch_mobile/features/client/project/data/models/client_dashboard_model.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ClientDashboardRemoteDataSource {
  Future<ClientDashboardModel> getDashboardData(String clientId);
}

class ClientDashboardRemoteDataSourceImpl implements ClientDashboardRemoteDataSource {
  final SupabaseClient client;

  ClientDashboardRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<ClientDashboardModel> getDashboardData(String clientId) async {
    try {
      final actualClientId = clientId == 'current_user' 
          ? client.auth.currentUser!.id 
          : clientId;

      final userResponse = await client
          .from('users')
          .select('full_name, avatar_url')
          .eq('id', actualClientId)
          .maybeSingle();

      final String name = userResponse != null ? (userResponse['full_name'] ?? 'User') : 'User';
      final String? avatarUrl = userResponse?['avatar_url'];

      final hour = DateTime.now().hour;
      String greeting = 'Selamat Pagi';
      if (hour >= 11 && hour < 15) {
        greeting = 'Selamat Siang';
      } else if (hour >= 15 && hour < 18) {
        greeting = 'Selamat Sore';
      } else if (hour >= 18) {
        greeting = 'Selamat Malam';
      }

      final projectsResponse = await client
          .from('projects')
          .select('''
            *,
            architect:architect_id(full_name),
            contractor:contractor_id(full_name),
            milestones(*)
          ''')
          .eq('client_id', actualClientId)
          .eq('status', 'in_progress')
          .order('created_at', ascending: false)
          .limit(3);

      final List<Map<String, dynamic>> ongoingProjects = projectsResponse.map((json) {
        String status = 'MENUNGGU';
        if (json['status'] == 'in_progress') status = 'BERJALAN';
        if (json['status'] == 'completed') status = 'SELESAI';
        if (json['status'] == 'review') status = 'REVIEW';

        String type = 'KONTRAKTOR';
        if (json['category'] == 'design_request') type = 'ARSITEK';

        String? profName;
        if (json['contractor'] != null) {
          profName = json['contractor']['full_name'];
        } else if (json['architect'] != null) {
          profName = json['architect']['full_name'];
        }

        final milestoneList = List<Map<String, dynamic>>.from(json['milestones'] ?? []);
        milestoneList.sort((a, b) {
          final aDate = a['created_at'] ?? '';
          final bDate = b['created_at'] ?? '';
          return aDate.compareTo(bDate);
        });

        String phase = 'Fase 1';
        double progressPercent = 0.0;

        if (milestoneList.isNotEmpty) {
          final totalMilestones = milestoneList.length;
          final completedMilestones = milestoneList.where((m) => m['status'] == 'completed').length;
          progressPercent = completedMilestones / totalMilestones;

          if (completedMilestones == totalMilestones) {
            phase = 'Selesai';
          } else {
            final activeIndex = milestoneList.indexWhere((m) => m['status'] != 'completed');
            if (activeIndex != -1) {
              phase = 'Fase ${activeIndex + 1}';
            } else {
              phase = 'Fase 1';
            }
          }
        }

        return {
          'id': json['id'],
          'name': json['title'] ?? '',
          'location': json['location'] ?? '',
          'start_date': json['start_date'] ?? '',
          'status': status,
          'phase': phase, 
          'progress_percent': progressPercent,
          'professional_name': profName,
          'professional_type': type,
          'end_date': json['end_date'],
          'deadline': json['deadline'],
        };
      }).toList();

      return ClientDashboardModel.fromJson({
        'client_name': name,
        'greeting': greeting,
        'avatar_url': avatarUrl,
        'ongoing_projects': ongoingProjects,
      });
    } catch (e, t) {
      debugPrint('Error fetching dashboard data: $e');
      SnackbarUtils.showError('Terjadi kesalahan saat mengambil data, coba lagi nanti');
      return ClientDashboardModel.fromJson({'client_name': 'User', 'greeting': 'Hello', 'avatar_url': null, 'ongoing_projects': []});
    }
  }
}
