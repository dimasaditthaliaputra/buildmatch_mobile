import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../models/contractor_project_request_model.dart';

abstract class ContractorProjectRequestRemoteDataSource {
  Future<List<ContractorProjectRequestModel>> getContractorProjectRequests();
}

class ContractorProjectRequestRemoteDataSourceImpl
    implements ContractorProjectRequestRemoteDataSource {
  final SupabaseClient client;

  ContractorProjectRequestRemoteDataSourceImpl({SupabaseClient? client})
    : client = client ?? Supabase.instance.client;

  @override
  Future<List<ContractorProjectRequestModel>>
  getContractorProjectRequests() async {
    try {
      final response = await client
          .from('projects')
          .select()
          .eq('category', 'build_request')
          .isFilter('contractor_id', null)
          .order('created_at', ascending: false);

      return (response as List)
          .map(
            (json) => ContractorProjectRequestModel.fromJson(
              json as Map<String, dynamic>,
            ),
          )
          .toList();
    } catch (e) {
      throw ServerException(
        'Gagal memuat penawaran proyek. Silakan coba lagi.',
      );
    }
  }
}
