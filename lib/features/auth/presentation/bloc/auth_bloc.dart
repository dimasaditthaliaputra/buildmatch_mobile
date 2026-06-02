import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:buildmatch_mobile/config/injection_container.dart';
import 'package:buildmatch_mobile/services/local_storage_service.dart';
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
    emit(AuthLoading());
    // Clear old cache to avoid race conditions
    try {
      await sl<LocalStorageService>().remove('cached_user_profile');
    } catch (_) {}

    final result = await loginUseCase(event.email, event.password);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthSuccess(user)),
    );
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Only save the data temporarily in state
    // We defer the actual signUp process to Setup Profile page
    emit(AuthRegisterTemporarySuccess(
      email: event.email,
      password: event.password,
      name: event.name,
    ));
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
      (_) => emit(AuthLoggedOut()),
    );
  }

  Future<void> _onGoogleLogin(
    AuthGoogleLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    // Clear old cache
    try {
      await sl<LocalStorageService>().remove('cached_user_profile');
    } catch (_) {}

    final result = await loginWithGoogleUseCase();
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthSuccess(user)),
    );
  }

  Future<void> _onGoogleRegister(
    AuthGoogleRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    // Clear old cache
    try {
      await sl<LocalStorageService>().remove('cached_user_profile');
    } catch (_) {}

    final result = await loginWithGoogleUseCase();
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthGoogleRegisterSuccess(user)),
    );
  }
}
