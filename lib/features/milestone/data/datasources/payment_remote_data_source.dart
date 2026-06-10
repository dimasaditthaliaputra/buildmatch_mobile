import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../services/supabase_service.dart';

class PaymentRemoteDataSource {
  // Gunakan baseUrl Supabase dari instance Supabase Anda
  final String supabaseUrl = 'https://pobzzmqtcgxcuhpaveed.supabase.co';

  /// Meminta token pembayaran Midtrans Snap dan URL redirect
  Future<Map<String, dynamic>> initiatePayment({
    required String milestoneId,
    String? progressId,
    required String projectId,
    required String senderId,
    required double amount,
  }) async {
    final session = SupabaseService.client.auth.currentSession;
    if (session == null) {
      throw Exception('Sesi pengguna tidak valid. Silakan login kembali.');
    }

    final response = await http.post(
      Uri.parse('$supabaseUrl/functions/v1/midtrans-charge'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      },
      body: jsonEncode({
        'milestone_id': milestoneId,
        'progress_id': progressId,
        'project_id': projectId,
        'sender_id': senderId,
        'amount': amount,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      try {
        final err = jsonDecode(response.body);
        throw Exception(err['error'] ?? 'Gagal menginisiasi pembayaran.');
      } catch (_) {
        throw Exception('Terjadi kesalahan saat menghubungi server pembayaran: ${response.statusCode}');
      }
    }
  }
}
