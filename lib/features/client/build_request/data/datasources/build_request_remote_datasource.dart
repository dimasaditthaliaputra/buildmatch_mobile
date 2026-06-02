import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/build_request_model.dart';

abstract class BuildRequestRemoteDataSource {
  Future<void> submitBuildRequest(BuildRequestModel model);
}

class BuildRequestRemoteDataSourceImpl implements BuildRequestRemoteDataSource {
  final SupabaseClient client;

  BuildRequestRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<void> submitBuildRequest(BuildRequestModel model) async {
    try {
      final user = client.auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      await client.from('projects').insert(model.toJson(user.id));
    } catch (e) {
      throw Exception('Failed to submit build request');
    }
  }
}
