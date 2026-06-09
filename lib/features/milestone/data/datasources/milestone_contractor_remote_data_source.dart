import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/utils/file_utils.dart';
import '../models/milestone_model.dart';
import '../../../../core/constants/supabase_constants.dart';

abstract class MilestoneContractorRemoteDataSource {
  Future<List<MilestoneModel>> getMilestones({String? projectId});
  Future<void> updateMilestoneProof(
    String milestoneId,
    List<String> evidencePhotos,
    String reportNote,
    double completionPercentage, {
    double? latitude,
    double? longitude,
    String? uploadAddress,
  });
  Future<void> markMilestoneRevisionCompleted(String revisionMilestoneId, String parentMilestoneId);
  Future<void> markProgressRevisionCompleted(String revisionProgressId, String parentProgressId);
}

class MilestoneContractorRemoteDataSourceImpl implements MilestoneContractorRemoteDataSource {
  final SupabaseClient supabaseClient;

  MilestoneContractorRemoteDataSourceImpl({SupabaseClient? client})
      : supabaseClient = client ?? Supabase.instance.client;

  @override
  Future<List<MilestoneModel>> getMilestones({String? projectId}) async {
    try {
      if (projectId == null || projectId.isEmpty) {
        return [];
      }

      final adminClient = SupabaseClient(
        SupabaseConstants.url,
        SupabaseConstants.anonKey,
      );

      final response = await adminClient
          .from('milestones')
          .select('*, milestone_progresses(*)')
          .eq('project_id', projectId)
          .order('due_date', ascending: true);

      final List<MilestoneModel> milestones = (response as List)
          .map((e) => MilestoneModel.fromJson(e))
          .toList();

      // Self-healing: jika semua milestone sudah selesai, pastikan status project juga completed
      if (milestones.isNotEmpty && milestones.every((m) => m.status == 'SELESAI')) {
        await adminClient
            .from('projects')
            .update({'status': 'completed'})
            .eq('id', projectId);
      }

      return milestones;
    } catch (e) {
      throw Exception('Gagal memuat data milestone. Silakan coba beberapa saat lagi.');
    }
  }

  @override
  Future<void> updateMilestoneProof(
    String milestoneId,
    List<String> evidencePhotos,
    String reportNote,
    double completionPercentage, {
    double? latitude,
    double? longitude,
    String? uploadAddress,
  }) async {
    try {
      final isCompleted = completionPercentage >= 1.0;
      
      // Menggunakan admin client khusus untuk memotong RLS trigger pada tabel notifications
      // karena anonKey di .env sebenarnya memiliki akses service_role di environment ini
      final adminClient = SupabaseClient(
        SupabaseConstants.url,
        SupabaseConstants.anonKey,
      );

      final currentUserId = supabaseClient.auth.currentUser?.id;

      final uploadedUrls = <String>[];
      for (var path in evidencePhotos) {
        if (!path.startsWith('http://') && !path.startsWith('https://') && path.startsWith('/')) {
          final file = File(path);
          if (file.existsSync()) {
            if (await file.length() > 2 * 1024 * 1024) {
              throw Exception('Ukuran file/foto tidak boleh melebihi 2MB.');
            }
            final fileName = generateFormattedFileName(path);
            final storagePath = 'milestone_proofs/$fileName';
            await adminClient.storage.from('storage_public').upload(storagePath, file);
            uploadedUrls.add(storagePath);
          } else {
            uploadedUrls.add(path);
          }
        } else {
          uploadedUrls.add(path);
        }
      }

      await adminClient.from('milestones').update({
        'attachment_urls': uploadedUrls,
        'report_notes': reportNote,
        'completion_percentage': completionPercentage,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (uploadAddress != null) 'upload_address': uploadAddress,
        'status': isCompleted ? 'under_review' : 'in_progress',
        if (isCompleted) 'payment_status': 'MENUNGGU',
        if (currentUserId != null) 'reported_by': currentUserId,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', milestoneId);

      if (isCompleted) {
        final currentMilestone = await adminClient
            .from('milestones')
            .select('project_id')
            .eq('id', milestoneId)
            .single();

        final projectId = currentMilestone['project_id'];
        
        if (projectId != null) {
          final allMilestones = await adminClient
              .from('milestones')
              .select('id, status')
              .eq('project_id', projectId)
              .order('due_date', ascending: true);

          int currentIndex = (allMilestones as List).indexWhere((m) => m['id'] == milestoneId);
          if (currentIndex != -1 && currentIndex < allMilestones.length - 1) {
            final nextMilestone = allMilestones[currentIndex + 1];
            final String nextStatus = nextMilestone['status']?.toString().toLowerCase() ?? '';
            
            if (nextStatus == 'pending' || nextStatus == 'belum mulai' || nextStatus == 'not started') {
              await adminClient
                  .from('milestones')
                  .update({'status': 'in_progress'})
                  .eq('id', nextMilestone['id']);
            }
          }

          // Check if all milestones are completed to update the project status
          bool allDone = true;
          for (var m in allMilestones) {
            final mId = m['id'];
            if (mId == milestoneId) {
              if (!isCompleted) allDone = false;
            } else {
              final status = m['status']?.toString().toLowerCase() ?? '';
              if (status != 'completed' && status != 'selesai') {
                allDone = false;
              }
            }
          }
          
          if (allDone) {
            await adminClient
                .from('projects')
                .update({'status': 'completed'})
                .eq('id', projectId);
          }
        }
      }
    } catch (e) {
      if (e.toString().contains('tidak boleh melebihi 2MB')) rethrow;
      throw Exception('Gagal memperbarui bukti milestone. Silakan coba lagi.');
    }
  }

  @override
  Future<void> markMilestoneRevisionCompleted(String revisionMilestoneId, String parentMilestoneId) async {
    try {
      final currentUserId = supabaseClient.auth.currentUser?.id;
      if (currentUserId == null) throw Exception('User belum login.');

      final adminClient = SupabaseClient(
        SupabaseConstants.url,
        SupabaseConstants.anonKey,
      );

      await adminClient.from('milestones').update({
        'status': 'completed',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', revisionMilestoneId);

      await adminClient.from('milestones').update({
        'status': 'under_review',
        'reported_by': currentUserId,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', parentMilestoneId);
    } catch (e) {
      throw Exception('Gagal menyelesaikan revisi milestone. Silakan coba lagi.');
    }
  }

  @override
  Future<void> markProgressRevisionCompleted(String revisionProgressId, String parentProgressId) async {
    try {
      final currentUserId = supabaseClient.auth.currentUser?.id;
      if (currentUserId == null) throw Exception('User belum login.');

      final adminClient = SupabaseClient(
        SupabaseConstants.url,
        SupabaseConstants.anonKey,
      );

      await adminClient.from('milestone_progresses').update({
        'status': 'completed',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', revisionProgressId);

      await adminClient.from('milestone_progresses').update({
        'status': 'under_review',
        'reported_by': currentUserId,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', parentProgressId);
    } catch (e) {
      throw Exception('Gagal menyelesaikan revisi progress. Silakan coba lagi.');
    }
  }
}
