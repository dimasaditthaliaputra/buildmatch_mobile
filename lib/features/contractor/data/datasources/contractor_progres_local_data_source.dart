import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/contractor_progres_model.dart';

abstract class ContractorProgresLocalDataSource {
  Future<List<JenisPekerjaanModel>> getJenisPekerjaan();
  Future<void> simpanProgres(ContractorProgresModel progres);
}

class ProgresLocalDataSourceImpl implements ContractorProgresLocalDataSource {
  final SupabaseClient client;

  ProgresLocalDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<List<JenisPekerjaanModel>> getJenisPekerjaan() async {
    await Future.delayed(const Duration(milliseconds: 300));

    final List<Map<String, dynamic>> templates = [
      {'id': '1', 'nama': 'Survei & Pondasi', 'persentase_otomatis': 0.25},
      {'id': '2', 'nama': 'Struktur Beton', 'persentase_otomatis': 0.45},
      {'id': '3', 'nama': 'Pemasangan Atap', 'persentase_otomatis': 0.60},
      {'id': '4', 'nama': 'Instalasi Listrik', 'persentase_otomatis': 0.70},
      {'id': '5', 'nama': 'Plesteran & Acian', 'persentase_otomatis': 0.80},
      {'id': '6', 'nama': 'Pemasangan Keramik', 'persentase_otomatis': 0.90},
      {'id': '7', 'nama': 'Finishing & Cat', 'persentase_otomatis': 1.0},
    ];

    return templates
        .map((e) => JenisPekerjaanModel.fromJson(e))
        .toList();
  }

  @override
  Future<void> simpanProgres(ContractorProgresModel progres) async {
    try {
      final currentUserId = client.auth.currentUser?.id;
      final jsonMap = progres.toJson();
      if (currentUserId != null) {
        jsonMap['reported_by'] = currentUserId;
      }

      // Hapus jsonMap['status'] karena tidak ada kolom status di database
      jsonMap.remove('status');
      
      // DEBUG: Cek apakah user saat ini adalah kontraktor dari project ini
      final milestone = await client.from('milestones').select('project_id').eq('id', progres.milestone_id).single();
      final project = await client.from('projects').select('contractor_id').eq('id', milestone['project_id']).single();
      print('DEBUG RLS: currentUserId=$currentUserId, project_contractor_id=${project['contractor_id']}');

      await client.from('milestone_progresses').insert(jsonMap);
      
      final isCompleted = progres.persentase >= 1.0;
      await client.from('milestones').update({
        'completion_percentage': progres.persentase,
        'status': isCompleted ? 'under_review' : 'in_progress',
        if (isCompleted) 'payment_status': 'MENUNGGU',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', progres.milestone_id);

      if (isCompleted) {
        final currentMilestone = await client
            .from('milestones')
            .select('project_id')
            .eq('id', progres.milestone_id)
            .single();

        final projectId = currentMilestone['project_id'];
        
        if (projectId != null) {
          final allMilestones = await client
              .from('milestones')
              .select('id, status')
              .eq('project_id', projectId)
              .order('due_date', ascending: true);

          int currentIndex = (allMilestones as List).indexWhere((m) => m['id'] == progres.milestone_id);
          if (currentIndex != -1 && currentIndex < allMilestones.length - 1) {
            final nextMilestone = allMilestones[currentIndex + 1];
            final String nextStatus = nextMilestone['status']?.toString().toLowerCase() ?? '';
            
            if (nextStatus == 'pending' || nextStatus == 'belum mulai' || nextStatus == 'not started') {
              await client
                  .from('milestones')
                  .update({'status': 'in_progress'})
                  .eq('id', nextMilestone['id']);
            }
          }
        }
      }
    } catch (e) {
      print('SUPABASE ERROR: $e');
      throw ServerException('Gagal menyimpan progres proyek: $e');
    }
  }
}