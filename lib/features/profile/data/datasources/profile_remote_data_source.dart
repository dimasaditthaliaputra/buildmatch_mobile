import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/utils/file_utils.dart';
import '../models/profile_model.dart';

abstract class ProfileRemoteDataSource {
  Future<void> saveProfile(ProfileModel profile);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final SupabaseClient client;

  ProfileRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<void> saveProfile(ProfileModel profile) async {
    final user = client.auth.currentUser;
    if (user == null) {
      throw Exception('User tidak terautentikasi.');
    }

    final userId = user.id;

    // 1. Upload files if they are local paths and not yet remote URLs
    String? avatarUrl = profile.avatarUrl;
    if (avatarUrl != null && avatarUrl.isNotEmpty && !avatarUrl.startsWith('http')) {
      avatarUrl = await _uploadFile('avatars', avatarUrl);
    }

    String? npwpFileUrl = profile.npwpFile;
    if (npwpFileUrl != null && npwpFileUrl.isNotEmpty && !npwpFileUrl.startsWith('http')) {
      npwpFileUrl = await _uploadFile('verifications', npwpFileUrl);
    }

    String? nibFileUrl = profile.nibFile;
    if (nibFileUrl != null && nibFileUrl.isNotEmpty && !nibFileUrl.startsWith('http')) {
      nibFileUrl = await _uploadFile('verifications', nibFileUrl);
    }

    String? certificationFileUrl = profile.certificationFile;
    if (certificationFileUrl != null && certificationFileUrl.isNotEmpty && !certificationFileUrl.startsWith('http')) {
      certificationFileUrl = await _uploadFile('verifications', certificationFileUrl);
    }

    // 2. Fetch role_id matching role name
    int? roleId;
    try {
      String roleName = profile.role.toLowerCase();
      if (roleName.contains('contractor') || roleName.contains('kontraktor')) {
        roleName = 'contractor_vendor';
      } else if (roleName.contains('architect') || roleName.contains('arsitek')) {
        roleName = 'architect';
      } else if (roleName.contains('client')) {
        roleName = 'client';
      }

      final roleResponse = await client
          .from('roles')
          .select('id')
          .eq('role_name', roleName)
          .maybeSingle();
      if (roleResponse != null) {
        roleId = roleResponse['id'] as int?;
      }
    } catch (_) {}

    if (roleId == null) {
      // Fallback mapping if DB query fails or returns null
      final roleLower = profile.role.toLowerCase();
      if (roleLower.contains('client')) {
        roleId = 2;
      } else if (roleLower.contains('architect') || roleLower.contains('arsitek')) {
        roleId = 3;
      } else if (roleLower.contains('contractor') || roleLower.contains('kontraktor')) {
        roleId = 4;
      }
    }

    // 3. Update public.users table
    final userUpdates = <String, dynamic>{
      'full_name': profile.name,
      'phone_number': profile.phone,
      'address': profile.address,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      userUpdates['avatar_url'] = avatarUrl;
    }

    if (roleId != null) {
      userUpdates['role_id'] = roleId;
    }

    // Set account status
    final isContractor = profile.role.toLowerCase().contains('contractor') || 
                         profile.role.toLowerCase().contains('kontraktor');
    final isArchitect = profile.role.toLowerCase().contains('architect') || 
                        profile.role.toLowerCase().contains('arsitek');
    final isProfessional = isContractor || isArchitect;

    if (isContractor) {
      userUpdates['status'] = 'pending_verification';
    } else {
      userUpdates['status'] = 'active';
    }

    await client.from('users').update(userUpdates).eq('id', userId);

    // 4. Professional-specific: Ensure professional_profiles exists
    if (isProfessional) {
      try {
        await client.from('professional_profiles').upsert({
          'id': userId,
          'bio': isContractor ? 'Profil Kontraktor ${profile.name}' : 'Profil Arsitek ${profile.name}',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (e) {
        throw Exception('Gagal membuat profil profesional: $e');
      }
    }

    // 5. Contractor-specific: Upsert to contractor_verifications
    if (isContractor) {
      final verificationData = {
        'professional_id': userId,
        'company_name': profile.name,
        'npwp_number': profile.npwpNumber ?? '',
        'npwp_file_url': npwpFileUrl ?? '',
        'nib_number': profile.nibNumber ?? '',
        'nib_file_url': nibFileUrl ?? '',
        'status': 'pending',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      await client.from('contractor_verifications').upsert(verificationData);
    }
  }

  Future<String> _uploadFile(String folder, String localPath) async {
    final file = File(localPath);
    if (!await file.exists()) {
      return localPath;
    }

    final fileName = generateFormattedFileName(localPath);
    final storagePath = '$folder/$fileName';

    await client.storage.from('storage_public').upload(
      storagePath,
      file,
      fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
    );

    return client.storage.from('storage_public').getPublicUrl(storagePath);
  }
}
