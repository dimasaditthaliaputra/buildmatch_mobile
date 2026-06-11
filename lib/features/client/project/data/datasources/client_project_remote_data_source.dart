import 'package:buildmatch_mobile/core/utils/snackbar_utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:buildmatch_mobile/core/utils/date_formatter.dart';
import '../models/client_project_model.dart';
import '../models/client_project_detail_model.dart';

abstract class ClientProjectRemoteDataSource {
  Future<List<ClientProjectModel>> getPenawaranProjects(String clientId);
  Future<List<ClientProjectModel>> getAllProjects(String clientId);
  Future<ClientProjectDetailModel> getProjectDetail(String projectId);
}

class ClientProjectRemoteDataSourceImpl implements ClientProjectRemoteDataSource {
  final SupabaseClient client;

  ClientProjectRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<List<ClientProjectModel>> getPenawaranProjects(String clientId) async {
    try {
      final actualClientId = clientId == 'current_user' 
          ? client.auth.currentUser!.id 
          : clientId;

      final response = await client
          .from('projects')
          .select('''
            *,
            architect:architect_id(full_name),
            contractor:contractor_id(full_name),
            milestones(*)
          ''')
          .eq('client_id', actualClientId)
          .order('created_at', ascending: false);

      final filteredList = response.where((json) {
        final category = json['category'];
        final architectId = json['architect_id'];
        final contractorId = json['contractor_id'];

        if (category == 'design_request' && architectId == null) {
          return true;
        }
        if (category == 'build_request' && contractorId == null) {
          return true;
        }
        return false;
      }).toList();

      return _mapToModels(filteredList);
    } catch (e) {
      SnackbarUtils.showError('Terjadi kesalahan saat mengambil data, coba lagi nanti');
      return [];
    }
  }

  @override
  Future<List<ClientProjectModel>> getAllProjects(String clientId) async {
    try {
      final actualClientId = clientId == 'current_user' 
          ? client.auth.currentUser!.id 
          : clientId;

      final response = await client
          .from('projects')
          .select('''
            *,
            architect:architect_id(full_name),
            contractor:contractor_id(full_name),
            milestones(*)
          ''')
          .eq('client_id', actualClientId)
          .order('created_at', ascending: false);

      final filteredList = response.where((json) {
        final category = json['category'];
        final architectId = json['architect_id'];
        final contractorId = json['contractor_id'];

        if (category == 'design_request' && architectId == null) {
          return false;
        }
        if (category == 'build_request' && contractorId == null) {
          return false;
        }
        return true;
      }).toList();

      return _mapToModels(filteredList);
    } catch (e) {
      SnackbarUtils.showError('Terjadi kesalahan saat mengambil data, coba lagi nanti');
      return [];
    }
  }

  @override
  Future<ClientProjectDetailModel> getProjectDetail(String projectId) async {
    try {
      final response = await client
          .from('projects')
          .select('''
            *,
            client:client_id(
              id,
              full_name,
              avatar_url
            ),
            architect:architect_id(
              id,
              full_name,
              avatar_url,
              address,
              contractor_verifications(status)
            ),
            contractor:contractor_id(
              id,
              full_name,
              avatar_url,
              address,
              contractor_verifications(status)
            ),
            milestones(*)
          ''')
          .eq('id', projectId)
          .maybeSingle();

      if (response == null) {
        throw Exception('Proyek tidak ditemukan');
      }

      return ClientProjectDetailModel.fromJson(response);
    } catch (e) {
      throw Exception('Gagal memuat detail proyek: $e');
    }
  }

  List<ClientProjectModel> _mapToModels(List<dynamic> data) {
    return data.map((json) {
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
      // Sort milestones chronologically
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
          // Find the first milestone that is NOT completed
          final activeIndex = milestoneList.indexWhere((m) => m['status'] != 'completed');
          if (activeIndex != -1) {
            phase = 'Fase ${activeIndex + 1}';
          } else {
            phase = 'Fase 1';
          }
        }
      }

      String startDateStr = '';
      String? endDateStr;

      if (milestoneList.isNotEmpty) {
        final validMilestones = milestoneList
            .where((m) => m['due_date'] != null && m['due_date'].toString().trim().isNotEmpty)
            .toList();
        if (validMilestones.isNotEmpty) {
          final sortedByDueDate = List<Map<String, dynamic>>.from(validMilestones);
          sortedByDueDate.sort((a, b) {
            final aDate = a['due_date'].toString();
            final bDate = b['due_date'].toString();
            return aDate.compareTo(bDate);
          });

          final firstDueDate = sortedByDueDate.first['due_date'].toString();
          final lastDueDate = sortedByDueDate.last['due_date'].toString();

          startDateStr = DateFormatter.formatString(firstDueDate);
          endDateStr = DateFormatter.formatString(lastDueDate);
        }
      }

      if (startDateStr.isEmpty) {
        startDateStr = DateFormatter.formatString(json['start_date']);
      }
      if (endDateStr == null || endDateStr.isEmpty) {
        endDateStr = json['end_date'] != null 
            ? DateFormatter.formatString(json['end_date'])
            : null;
      }

      return ClientProjectModel(
        id: json['id'],
        name: json['title'] ?? '',
        location: json['location'] ?? '',
        startDate: startDateStr,
        status: status,
        phase: phase, 
        progressPercent: progressPercent,
        professionalName: profName,
        professionalType: type,
        endDate: endDateStr,
        deadline: json['deadline'] != null
            ? DateFormatter.formatString(json['deadline'])
            : null,
        createdAt: json['created_at'],
        dbStatus: json['status'],
      );
    }).toList();
  }
}
