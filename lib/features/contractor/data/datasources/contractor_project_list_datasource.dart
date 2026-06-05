import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../services/supabase_service.dart';
import '../../domain/entities/contractor_project_list_entity.dart';
import '../models/contractor_project_list_model.dart';

abstract class ContractorProjectListRemoteDataSource {
  Future<List<ContractorProjectListEntity>> getProjects();
  Future<List<ContractorProjectListEntity>> getProjectsByStatus(ProjectStatus status);
}

class ContractorProjectRemoteDataSourceImpl
    implements ContractorProjectListRemoteDataSource {
  final SupabaseClient supabaseClient = SupabaseService.client;

  ContractorProjectRemoteDataSourceImpl();

  @override
  Future<List<ContractorProjectListModel>> getProjects() async {
    try {
      final user = supabaseClient.auth.currentUser;
      String currentContractorId;
      if (user == null) {
        // --- KODE ASLI ---
        throw const ServerException('User belum login');
        
        // --- KODE TESTING ---
        // currentContractorId = _testContractorId;
      } else {
        currentContractorId = user.id;
      }

      final response = await supabaseClient
          .from('projects')
          .select('id, title, location, start_date, status, client:users!projects_client_id_fkey(full_name)')
          .eq('contractor_id', currentContractorId)
          .order('start_date', ascending: false);

      return (response as List)
          .map((json) => ContractorProjectListModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (_) {
      throw const ServerException('Gagal memuat daftar proyek. Silakan coba lagi.'); 
    } catch (e) {
      if (e is ServerException) rethrow;
      throw const ServerException('Gagal memuat daftar proyek. Silakan coba lagi.'); 
    }
  }

  @override
  Future<List<ContractorProjectListModel>> getProjectsByStatus(
    ProjectStatus status,
  ) async {
    try {
      final user = supabaseClient.auth.currentUser;
      String currentContractorId;
      if (user == null) {
        // --- KODE ASLI ---
        throw const ServerException('User belum login');
        
        // --- KODE TESTING ---
        // currentContractorId = _testContractorId;
      } else {
        currentContractorId = user.id;
      }
      
      final statusStr = status == ProjectStatus.berjalan ? 'in_progress' : 'completed';
      
      final response = await supabaseClient
          .from('projects')
          .select('id, title, location, start_date, status, client:users!projects_client_id_fkey(full_name)')
          .eq('contractor_id', currentContractorId)
          .eq('status', statusStr)
          .order('start_date', ascending: false);

      return (response as List)
          .map((json) => ContractorProjectListModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (_) {
      throw const ServerException('Gagal memuat daftar proyek. Silakan coba lagi.'); 
    } catch (e) {
      if (e is ServerException) rethrow;
      throw const ServerException('Gagal memuat daftar proyek. Silakan coba lagi.'); 
    }
  }
}