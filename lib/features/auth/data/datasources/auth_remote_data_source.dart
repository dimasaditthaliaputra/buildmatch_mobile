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
      String msg = e.message;
      if (msg.toLowerCase().contains('invalid login credentials') ||
          msg.toLowerCase().contains('user not found') ||
          msg.toLowerCase().contains('user_not_found') ||
          msg.toLowerCase().contains('email tidak ditemukan')) {
        try {
          final emailCheck = await _client
              .from('users')
              .select('id')
              .eq('email', email)
              .maybeSingle();
          if (emailCheck == null) {
            msg = 'akun belum terdaftar';
          } else {
            msg = 'password salah';
          }
        } catch (_) {}
      }
      throw AuthException(msg);
    } on supa.AuthException catch (e) {
      String msg = e.message;
      if (msg.toLowerCase().contains('invalid login credentials') ||
          msg.toLowerCase().contains('user not found') ||
          msg.toLowerCase().contains('user_not_found') ||
          msg.toLowerCase().contains('email tidak ditemukan')) {
        try {
          final emailCheck = await _client
              .from('users')
              .select('id')
              .eq('email', email)
              .maybeSingle();
          if (emailCheck == null) {
            msg = 'akun belum terdaftar';
          } else {
            msg = 'password salah';
          }
        } catch (_) {}
      }
      throw AuthException(msg);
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
      final googleClientId = SupabaseConstants.googleWebClientId;
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: googleClientId.isEmpty ? null : googleClientId,
      );

      // Force account chooser by signing out any cached previous session
      try {
        await googleSignIn.signOut();
      } catch (_) {}

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        throw const AuthException('Terjadi kesalahan');
      }

      if (!isRegister) {
        // Check if user is already registered in the public.users table
        final emailCheck = await _client
            .from('users')
            .select('id')
            .eq('email', googleUser.email)
            .maybeSingle();

        if (emailCheck == null) {
          throw const AuthException('akun belum terdaftar');
        }
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      final String? accessToken = googleAuth.accessToken;

      if (idToken == null) {
        throw const AuthException('Terjadi kesalahan');
      }

      final response = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      if (response.user == null) {
        throw const AuthException('Terjadi kesalahan');
      }

      return UserModel.fromSupabaseUser(response.user!);
    } on AuthException catch (_) {
      rethrow;
    } on AuthApiException catch (_) {
      throw const AuthException('Terjadi kesalahan');
    } on supa.AuthException catch (_) {
      throw const AuthException('Terjadi kesalahan');
    } catch (_) {
      throw const ServerException('Terjadi kesalahan');
    }
  }
}
