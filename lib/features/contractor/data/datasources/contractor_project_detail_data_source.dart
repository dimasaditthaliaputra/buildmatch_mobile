import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../models/contractor_project_detail_model.dart';

abstract class ContractorProjectDetailRemoteDataSource {
  Future<ContractorProjectDetailModel> getProjectDetail(String id);
}

class ContractorProjectDetailRemoteDataSourceImpl implements ContractorProjectDetailRemoteDataSource {
  final SupabaseClient client;

  ContractorProjectDetailRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<ContractorProjectDetailModel> getProjectDetail(String id) async {
    try {
      final response = await client
          .from('projects')
          .select('*, client:users!projects_client_id_fkey(*), project_bids(*)')
          .eq('id', id)
          .single();

      return ContractorProjectDetailModel.fromJson(response);
    } catch (e) {
      throw ServerException('Gagal memuat detail proyek. Silakan coba lagi.');
    }
  }
}