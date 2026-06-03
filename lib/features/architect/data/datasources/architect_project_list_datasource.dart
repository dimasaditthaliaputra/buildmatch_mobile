import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../services/supabase_service.dart';
import '../../domain/entities/architect_project_list_entity.dart';
import '../models/architect_project_list_model.dart';

abstract class ArchitectProjectListRemoteDataSource {
  Future<List<ArchitectProjectListEntity>> getProjects();
  Future<List<ArchitectProjectListEntity>> getProjectsByStatus(ProjectStatus status);
}

class ArchitectProjectRemoteDataSourceImpl
    implements ArchitectProjectListRemoteDataSource {
  final SupabaseClient supabaseClient = SupabaseService.client;

  ArchitectProjectRemoteDataSourceImpl();

  @override
  Future<List<ArchitectProjectListModel>> getProjects() async {
    try {
      final user = supabaseClient.auth.currentUser;
      String currentArchitectId;
      if (user == null) {
        throw const ServerException('User belum login');
      } else {
        currentArchitectId = user.id;
      }

      final response = await supabaseClient
          .from('projects')
          .select('id, title, location, start_date, status, client:users!projects_client_id_fkey(full_name)')
          .eq('architect_id', currentArchitectId)
          .order('start_date', ascending: false);

      return (response as List)
          .map((json) => ArchitectProjectListModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw ServerException(e.message); 
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(e.toString()); 
    }
  }

  @override
  Future<List<ArchitectProjectListModel>> getProjectsByStatus(
    ProjectStatus status,
  ) async {
    try {
      final user = supabaseClient.auth.currentUser;
      String currentArchitectId;
      if (user == null) {
        throw const ServerException('User belum login');
      } else {
        currentArchitectId = user.id;
      }
      
      final statusStr = status == ProjectStatus.berjalan ? 'in_progress' : 'completed';
      
      final response = await supabaseClient
          .from('projects')
          .select('id, title, location, start_date, status, client:users!projects_client_id_fkey(full_name)')
          .eq('architect_id', currentArchitectId)
          .eq('status', statusStr)
          .order('start_date', ascending: false);

      return (response as List)
          .map((json) => ArchitectProjectListModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw ServerException(e.message); 
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(e.toString()); 
    }
  }
}