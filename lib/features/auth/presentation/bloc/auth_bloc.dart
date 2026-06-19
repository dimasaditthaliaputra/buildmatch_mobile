import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:buildmatch_mobile/config/injection_container.dart';
import 'package:buildmatch_mobile/services/local_storage_service.dart';
import 'package:buildmatch_mobile/services/push_notification_service.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/login_with_google_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final LogoutUseCase logoutUseCase;
  final LoginWithGoogleUseCase loginWithGoogleUseCase;

  AuthBloc({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.logoutUseCase,
    required this.loginWithGoogleUseCase,
  }) : super(AuthInitial()) {
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthGoogleLoginRequested>(_onGoogleLogin);
    on<AuthGoogleRegisterRequested>(_onGoogleRegister);
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    debugPrint('[AUTH] Login Attempt');
    emit(AuthLoading());
    // Clear old cache to avoid race conditions
    try {
      await sl<LocalStorageService>().remove('cached_user_profile');
    } catch (_) {}

    final result = await loginUseCase(event.email, event.password);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) {
        debugPrint('[AUTH] Auth Success');
        PushNotificationService.setUserId(user.id);
        emit(AuthSuccess(user));
      },
    );
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      // Clear old cache to avoid race conditions
      try {
        await sl<LocalStorageService>().remove('cached_user_profile');
      } catch (_) {}

      final result = await registerUseCase(
        event.email,
        event.password,
        event.name,
      );
      
      bool shouldAttemptLogin = false;
      dynamic registerFailure;
      dynamic registerUser;

      result.fold(
        (failure) {
          registerFailure = failure;
          final String errorMsg = failure.message.toLowerCase();
          if (errorMsg.contains('already registered') || errorMsg.contains('already exists')) {
            shouldAttemptLogin = true;
          }
        },
        (user) {
          registerUser = user;
        },
      );

      if (shouldAttemptLogin) {
        final loginResult = await loginUseCase(event.email, event.password);
        loginResult.fold(
          (loginFailure) => emit(AuthError(registerFailure.message)),
          (user) => emit(AuthSuccess(user)),
        );
      } else if (registerFailure != null) {
        emit(AuthError(registerFailure.message));
      } else if (registerUser != null) {
        emit(AuthRegisterSuccess(registerUser));
      }
    } catch (e) {
      emit(AuthError('Terjadi kesalahan tidak terduga: ${e.toString()}'));
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await logoutUseCase();
    
    // Clear cache immediately on logout
    try {
      await sl<LocalStorageService>().remove('cached_user_profile');
    } catch (_) {}

    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) {
        PushNotificationService.removeUserId();
        emit(AuthLoggedOut());
      },
    );
  }

  Future<void> _onGoogleLogin(
    AuthGoogleLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    debugPrint('[AUTH BLOC] _onGoogleLogin: started');
    emit(AuthLoading());
    // Clear old cache
    try {
      await sl<LocalStorageService>().remove('cached_user_profile');
    } catch (_) {}

    final result = await loginWithGoogleUseCase(isRegister: false);
    result.fold(
      (failure) {
        debugPrint('[AUTH BLOC] _onGoogleLogin: FAILED → ${failure.message}');
        emit(AuthError(failure.message));
      },
      (user) {
        debugPrint('[AUTH BLOC] _onGoogleLogin: SUCCESS → userId=${user.id} | email=${user.email}');
        PushNotificationService.setUserId(user.id);
        emit(AuthSuccess(user));
      },
    );
  }

  Future<void> _onGoogleRegister(
    AuthGoogleRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    debugPrint('[AUTH BLOC] _onGoogleRegister: started');
    emit(AuthLoading());
    // Clear old cache
    try {
      await sl<LocalStorageService>().remove('cached_user_profile');
    } catch (_) {}

    final result = await loginWithGoogleUseCase(isRegister: true);
    result.fold(
      (failure) {
        debugPrint('[AUTH BLOC] _onGoogleRegister: FAILED → ${failure.message}');
        emit(AuthError(failure.message));
      },
      (user) {
        debugPrint('[AUTH BLOC] _onGoogleRegister: SUCCESS → userId=${user.id} | email=${user.email}');
        emit(AuthGoogleRegisterSuccess(user));
      },
    );
  }
}
