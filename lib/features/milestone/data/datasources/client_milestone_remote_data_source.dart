import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/client_milestone_model.dart';

abstract class ClientMilestoneRemoteDataSource {
  Future<List<ClientMilestoneModel>> getMilestonesByProject({
    required String projectId,
  });
}

class ClientMilestoneRemoteDataSourceImpl
    implements ClientMilestoneRemoteDataSource {
  final SupabaseClient supabaseClient;

  ClientMilestoneRemoteDataSourceImpl({SupabaseClient? client})
      : supabaseClient = client ?? Supabase.instance.client;

  @override
  Future<List<ClientMilestoneModel>> getMilestonesByProject({
    required String projectId,
  }) async {
    final response = await supabaseClient
        .from('milestones')
        .select()
        .eq('project_id', projectId)
        .order('created_at', ascending: true);

    return (response as List)
        .map((e) => ClientMilestoneModel.fromJson(e))
        .toList();
  }
}
