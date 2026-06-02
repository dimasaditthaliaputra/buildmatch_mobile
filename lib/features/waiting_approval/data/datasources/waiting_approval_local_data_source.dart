import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/verification_status.dart';

abstract class WaitingApprovalLocalDataSource {
  Future<VerificationStatus> getVerificationStatus();
}

class WaitingApprovalLocalDataSourceImpl implements WaitingApprovalLocalDataSource {
  @override
  Future<VerificationStatus> getVerificationStatus() async {
    final client = Supabase.instance.client;
    final currentUser = client.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }
    
    final response = await client
        .from('users')
        .select('status, full_name')
        .eq('id', currentUser.id)
        .maybeSingle();
        
    if (response == null) {
      throw Exception('User not found');
    }
    
    return VerificationStatus(
      status: response['status'] ?? 'pending_verification',
      companyName: response['full_name'] ?? 'Perusahaan Anda',
      remarks: 'Menunggu dokumen Anda divalidasi oleh Tim Admin kami.',
      verifiedAt: null,
    );
  }
}
