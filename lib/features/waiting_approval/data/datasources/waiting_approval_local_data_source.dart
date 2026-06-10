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
    
    // Fetch user full_name from 'users' table
    final userResponse = await client
        .from('users')
        .select('full_name')
        .eq('id', currentUser.id)
        .maybeSingle();
        
    final companyName = userResponse?['full_name'] ?? 'Perusahaan Anda';

    // Fetch verification status from 'contractor_verifications' table
    final verifResponse = await client
        .from('contractor_verifications')
        .select('status, admin_notes, verified_at')
        .eq('professional_id', currentUser.id)
        .maybeSingle();

    if (verifResponse == null) {
      return VerificationStatus(
        status: 'pending',
        companyName: companyName,
        remarks: 'Menunggu dokumen Anda divalidasi oleh Tim Admin kami.',
        verifiedAt: null,
      );
    }

    final status = verifResponse['status'] ?? 'pending';
    final remarks = verifResponse['admin_notes'] ?? (status == 'rejected'
        ? 'Dokumen verifikasi Anda ditolak oleh Admin. Silakan hubungi dukungan kami.'
        : 'Menunggu dokumen Anda divalidasi oleh Tim Admin kami.');
    final verifiedAtStr = verifResponse['verified_at'] as String?;
    final verifiedAt = verifiedAtStr != null ? DateTime.tryParse(verifiedAtStr) : null;

    return VerificationStatus(
      status: status,
      companyName: companyName,
      remarks: remarks,
      verifiedAt: verifiedAt,
    );
  }
}
