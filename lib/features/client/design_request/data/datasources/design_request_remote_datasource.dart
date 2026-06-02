import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/design_request_model.dart';

abstract class DesignRequestRemoteDataSource {
  Future<void> submitDesignRequest(DesignRequestModel model);
}

class DesignRequestRemoteDataSourceImpl implements DesignRequestRemoteDataSource {
  final SupabaseClient client;

  DesignRequestRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<void> submitDesignRequest(DesignRequestModel model) async {
    try {
      final user = client.auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      await client.from('projects').insert(model.toJson(user.id));
    } catch (e) {
      throw Exception('Failed to submit design request');
    }
  }
}
