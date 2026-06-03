import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../models/architect_project_detail_model.dart';

abstract class ArchitectProjectDetailRemoteDataSource {
  Future<ArchitectProjectDetailModel> getProjectDetail(String id);
}

class ArchitectProjectDetailRemoteDataSourceImpl implements ArchitectProjectDetailRemoteDataSource {
  final SupabaseClient client;

  ArchitectProjectDetailRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<ArchitectProjectDetailModel> getProjectDetail(String id) async {
    try {
      final response = await client
          .from('projects')
          .select('*, client:users!projects_client_id_fkey(*), project_bids(*)')
          .eq('id', id)
          .single();

      return ArchitectProjectDetailModel.fromJson(response);
    } catch (e) {
      throw ServerException('Gagal memuat detail proyek: ${e.toString()}');
    }
  }
}
