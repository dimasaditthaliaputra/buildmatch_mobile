import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;
import 'package:supabase_flutter/supabase_flutter.dart' as supa show AuthException;
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../services/supabase_service.dart';
import '../models/user_model.dart';

import 'package:google_sign_in/google_sign_in.dart';

/// Kontrak data source remote untuk fitur Auth.
abstract class AuthRemoteDataSource {
  Future<UserModel> login(String email, String password);
  Future<UserModel> register(String email, String password, String name);
  Future<UserModel> loginWithGoogle({bool isRegister = false});
  Future<void> logout();
  UserModel? getCurrentUser();
}

/// Implementasi AuthRemoteDataSource menggunakan Supabase Auth.
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final _client = SupabaseService.client;

  @override
  Future<UserModel> login(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user == null) {
        throw const AuthException('Login gagal: user tidak ditemukan');
      }
      return UserModel.fromSupabaseUser(response.user!);
    } on AuthApiException catch (e) {
      throw AuthException(e.message);
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<UserModel> register(String email, String password, String name) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );
      if (response.user == null) {
        throw const AuthException('Register gagal');
      }
      return UserModel.fromSupabaseUser(response.user!);
    } on AuthApiException catch (e) {
      throw AuthException(e.message);
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } on AuthApiException catch (e) {
      throw AuthException(e.message);
    } on supa.AuthException catch (e) {
      throw AuthException(e.message);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  UserModel? getCurrentUser() {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return UserModel.fromSupabaseUser(user);
  }

  @override
  Future<UserModel> loginWithGoogle({bool isRegister = false}) async {
    try {
      debugPrint('[GOOGLE AUTH] Step 1: Starting Google Sign-In (isRegister=$isRegister)');

      final googleClientId = SupabaseConstants.googleWebClientId;
      debugPrint('[GOOGLE AUTH] Step 2: Using clientId=${googleClientId.isEmpty ? "(null/default)" : googleClientId}');

      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: googleClientId.isEmpty ? null : googleClientId,
      );

      // Force account chooser by signing out any cached previous session
      try {
        await googleSignIn.signOut();
        debugPrint('[GOOGLE AUTH] Step 3: Previous Google session cleared');
      } catch (e) {
        debugPrint('[GOOGLE AUTH] Step 3: signOut skipped: $e');
      }

      debugPrint('[GOOGLE AUTH] Step 4: Opening Google account picker...');
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        debugPrint('[GOOGLE AUTH] Step 4: User cancelled Google Sign-In');
        throw const AuthException('Proses masuk dibatalkan');
      }

      debugPrint('[GOOGLE AUTH] Step 5: Google user selected: ${googleUser.email}');

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      final String? accessToken = googleAuth.accessToken;

      debugPrint('[GOOGLE AUTH] Step 6: idToken=${idToken != null ? "present (${idToken.length} chars)" : "NULL"} | accessToken=${accessToken != null ? "present" : "NULL"}');

      if (idToken == null) {
        debugPrint('[GOOGLE AUTH] Step 6: FAILED - idToken is null');
        throw const AuthException('Token autentikasi tidak valid. Coba lagi.');
      }

      debugPrint('[GOOGLE AUTH] Step 7: Calling Supabase signInWithIdToken...');
      final response = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      debugPrint('[GOOGLE AUTH] Step 8: Supabase response received. user=${response.user?.id ?? "NULL"} | session=${response.session != null ? "present" : "NULL"}');

      if (response.user == null) {
        debugPrint('[GOOGLE AUTH] Step 8: FAILED - response.user is null');
        throw const AuthException('Login gagal: respons Supabase tidak valid.');
      }

      debugPrint('[GOOGLE AUTH] Step 9: SUCCESS - User authenticated: ${response.user!.email}');
      return UserModel.fromSupabaseUser(response.user!);
    } on AuthException catch (e) {
      debugPrint('[GOOGLE AUTH] CAUGHT AuthException: ${e.message}');
      rethrow;
    } on AuthApiException catch (e) {
      // AuthApiException berisi pesan error spesifik dari Supabase API
      debugPrint('[GOOGLE AUTH] CAUGHT AuthApiException: ${e.message} | statusCode=${e.statusCode}');
      throw AuthException('Login Google gagal: ${e.message}');
    } on supa.AuthException catch (e) {
      debugPrint('[GOOGLE AUTH] CAUGHT supa.AuthException: ${e.message}');
      throw AuthException('Login Google gagal: ${e.message}');
    } catch (e, stackTrace) {
      debugPrint('[GOOGLE AUTH] CAUGHT unexpected exception: $e');
      debugPrint('[GOOGLE AUTH] StackTrace: $stackTrace');
      throw ServerException('Terjadi kesalahan tidak terduga: ${e.toString()}');
    }
  }
}
