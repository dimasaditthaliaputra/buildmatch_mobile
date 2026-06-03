import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../models/architect_project_request_model.dart';

abstract class ArchitectProjectRequestRemoteDataSource {
  Future<List<ArchitectProjectRequestModel>> getArchitectProjectRequests();
}

class ArchitectProjectRequestRemoteDataSourceImpl
    implements ArchitectProjectRequestRemoteDataSource {
  final SupabaseClient client;

  ArchitectProjectRequestRemoteDataSourceImpl({SupabaseClient? client})
    : client = client ?? Supabase.instance.client;

  @override
  Future<List<ArchitectProjectRequestModel>> getArchitectProjectRequests() async {
    try {
      final response = await client
          .from('projects')
          .select()
          .eq('category', 'design_request')
          .isFilter('architect_id', null)
          .order('created_at', ascending: false);

      return (response as List)
          .map(
            (json) => ArchitectProjectRequestModel.fromJson(
              json as Map<String, dynamic>,
            ),
          )
          .toList();
    } catch (e) {
      throw ServerException(
        'Gagal memuat penawaran proyek arsitek: ${e.toString()}',
      );
    }
  }
}
