import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/supabase_constants.dart';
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
    final adminClient = SupabaseClient(
      SupabaseConstants.url,
      SupabaseConstants.anonKey,
    );

    final response = await adminClient
        .from('milestones')
        .select('*, milestone_progresses(*)')
        .eq('project_id', projectId)
        .order('due_date', ascending: true);

    print('Fetched ${response.length} milestones');
    if (response.isNotEmpty) {
      print('First milestone progresses: ${(response[0] as Map)['milestone_progresses']}');
    }

    return (response as List)
        .map((e) => ClientMilestoneModel.fromJson(e))
        .toList();
  }
}
