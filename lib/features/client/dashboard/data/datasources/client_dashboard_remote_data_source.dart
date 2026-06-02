import 'package:buildmatch_mobile/core/utils/snackbar_utils.dart';
import 'package:buildmatch_mobile/features/client/project/data/models/client_dashboard_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ClientDashboardRemoteDataSource {
  Future<ClientDashboardModel> getDashboardData(String clientId);
}

class ClientDashboardRemoteDataSourceImpl implements ClientDashboardRemoteDataSource {
  final SupabaseClient client;

  ClientDashboardRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<ClientDashboardModel> getDashboardData(String clientId) async {
    try {
      final actualClientId = clientId == 'current_user' 
          ? client.auth.currentUser!.id 
          : clientId;

      final userResponse = await client
          .from('users')
          .select('full_name, avatar_url')
          .eq('id', actualClientId)
          .maybeSingle();

      final String name = userResponse != null ? (userResponse['full_name'] ?? 'User') : 'User';
      final String? avatarUrl = userResponse?['avatar_url'];

      final hour = DateTime.now().hour;
      String greeting = 'Selamat Pagi';
      if (hour >= 11 && hour < 15) greeting = 'Selamat Siang';
      else if (hour >= 15 && hour < 18) greeting = 'Selamat Sore';
      else if (hour >= 18) greeting = 'Selamat Malam';

      // Fetch "popular_projects" which are actually professionals for hire
      final professionalsResponse = await client
          .from('users')
          .select('id, full_name, avatar_url, roles!inner(role_name)')
          .inFilter('role_id', [3, 4])
          .limit(5);

      final List<Map<String, dynamic>> popularProjects = professionalsResponse.map((row) {
        String type = 'Arsitek';
        if (row['roles']?['role_name'] == 'contractor_vendor') {
          type = 'Kontraktor';
        }
        return {
          'id': row['id'],
          'name': row['full_name'] ?? 'Tidak Diketahui',
          'type': type,
          'rating': 4.5, 
          'image_url': row['avatar_url'],
          'is_favorited': false,
        };
      }).toList();

      return ClientDashboardModel.fromJson({
        'client_name': name,
        'greeting': greeting,
        'avatar_url': avatarUrl,
        'popular_projects': popularProjects,
      });
    } catch (e) {
      SnackbarUtils.showError('Terjadi kesalahan saat mengambil data, coba lagi nanti');
      return ClientDashboardModel.fromJson({'client_name': 'User', 'greeting': 'Hello', 'avatar_url': null, 'popular_projects': []});
    }
  }
}
