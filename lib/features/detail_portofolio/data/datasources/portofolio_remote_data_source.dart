import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/utils/file_utils.dart';
import '../../../../core/error/exceptions.dart';
import '../models/portofolio_model.dart';

abstract class PortofolioRemoteDataSource {
  Future<List<PortofolioModel>> getPortofolios(String professionalId);
  Future<PortofolioModel?> getLatestPortofolio(String professionalId);
  Future<String> getUserRole(String userId);
  Future<PortofolioModel> createPortofolio(PortofolioModel model, String professionalId);
  Future<PortofolioModel> updatePortofolio(String id, PortofolioModel model);
  Future<void> deletePortofolio(String id);
  Future<List<String>> uploadImages(List<String> localPaths);
}

class PortofolioRemoteDataSourceImpl implements PortofolioRemoteDataSource {
  final SupabaseClient client;

  PortofolioRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<List<PortofolioModel>> getPortofolios(String professionalId) async {
    try {
      final response = await client
          .from('portfolios')
          .select()
          .eq('professional_id', professionalId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => PortofolioModel.fromJson(json))
          .toList();
    } catch (e) {
      throw ServerException('Gagal memuat daftar portofolio: ${e.toString()}');
    }
  }

  @override
  Future<PortofolioModel?> getLatestPortofolio(String professionalId) async {
    try {
      final response = await client
          .from('portfolios')
          .select()
          .eq('professional_id', professionalId)
          .order('created_at', ascending: false)
          .maybeSingle();

      if (response == null) return null;
      return PortofolioModel.fromJson(response);
    } catch (e) {
      throw ServerException('Gagal memuat portofolio: ${e.toString()}');
    }
  }

  @override
  Future<String> getUserRole(String userId) async {
    try {
      if (userId == 'mock-user-123' || userId == '00000000-0000-0000-0000-000000000000') {
        return 'arsitek';
      }
      final response = await client
          .from('users')
          .select('*, roles(role_name)')
          .eq('id', userId)
          .maybeSingle();

      if (response == null) return 'client';
      Map<String, dynamic>? rolesMap;
      final rawRoles = response['roles'];
      if (rawRoles is Map) {
        rolesMap = rawRoles.map((key, value) => MapEntry(key.toString(), value));
      } else if (rawRoles is List && rawRoles.isNotEmpty && rawRoles.first is Map) {
        rolesMap = (rawRoles.first as Map).map((key, value) => MapEntry(key.toString(), value));
      }
      final rawRoleName = rolesMap?['role_name'] as String? ?? 'client';
      
      final lower = rawRoleName.toLowerCase();
      if (lower.contains('arsitek') || lower.contains('architect')) return 'arsitek';
      if (lower.contains('kontraktor') || lower.contains('contractor')) {
        return 'kontraktor';
      }
      return 'client';
    } catch (e) {
      return 'client'; 
    }
  }

  @override
  Future<PortofolioModel> createPortofolio(PortofolioModel model, String professionalId) async {
    try {
      final userResponse = await client
          .from('users')
          .select('full_name')
          .eq('id', professionalId)
          .maybeSingle();
      final String name = userResponse?['full_name'] as String? ?? 'Profesional';

      await client.from('professional_profiles').upsert({
        'id': professionalId,
        'bio': 'Profil $name',
      });

      final data = model.toJson();
      data['professional_id'] = professionalId;
      data.remove('id');

      final response = await client
          .from('portfolios')
          .insert(data)
          .select()
          .single();

      return PortofolioModel.fromJson(response);
    } catch (e) {
      throw ServerException('Gagal menambahkan portofolio: ${e.toString()}');
    }
  }

  @override
  Future<PortofolioModel> updatePortofolio(String id, PortofolioModel model) async {
    try {
      final updates = model.toJson();
      updates.remove('id');
      updates.remove('professional_id');

      final response = await client
          .from('portfolios')
          .update(updates)
          .eq('id', id)
          .select()
          .single();

      return PortofolioModel.fromJson(response);
    } catch (e) {
      throw ServerException('Gagal memperbarui portofolio: ${e.toString()}');
    }
  }

  @override
  Future<void> deletePortofolio(String id) async {
    try {
      await client.from('portfolios').delete().eq('id', id);
    } catch (e) {
      throw ServerException('Gagal menghapus portofolio: ${e.toString()}');
    }
  }

  @override
  Future<List<String>> uploadImages(List<String> localPaths) async {
    try {
      final List<String> uploadedUrls = [];
      for (final path in localPaths) {
        if (path.startsWith('http')) {
          uploadedUrls.add(path);
          continue;
        }

        final file = File(path);
        if (!await file.exists()) continue;

        final fileName = generateFormattedFileName(path);
        final storagePath = 'portfolios/$fileName';

        await client.storage.from('storage_public').upload(
          storagePath,
          file,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );

        final publicUrl = client.storage.from('storage_public').getPublicUrl(storagePath);
        uploadedUrls.add(publicUrl);
      }
      return uploadedUrls;
    } catch (e) {
      throw ServerException('Gagal mengunggah gambar: ${e.toString()}');
    }
  }
}