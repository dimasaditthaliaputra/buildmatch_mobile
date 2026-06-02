import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/usecases/setup_profile_usecase.dart';
import 'profile_event.dart';
import 'profile_state.dart';

import 'package:buildmatch_mobile/features/auth/domain/usecases/register_usecase.dart';
import 'package:buildmatch_mobile/features/auth/domain/usecases/login_usecase.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final SetupProfileUseCase setupProfileUseCase;
  final RegisterUseCase registerUseCase;
  final LoginUseCase loginUseCase;

  ProfileBloc({
    required this.setupProfileUseCase,
    required this.registerUseCase,
    required this.loginUseCase,
  }) : super(ProfileInitial()) {
    on<SubmitProfileEvent>(_onSubmitProfile);
  }

  Future<void> _onSubmitProfile(
    SubmitProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileSubmitting());

    final currentUser = Supabase.instance.client.auth.currentUser;
    
    if (currentUser == null) {
      final registerResult = await registerUseCase(
        event.email,
        event.password,
        event.profile.name ?? '',
      );
      
      if (registerResult.isLeft()) {
        final failure = registerResult.fold((l) => l, (r) => null);
        emit(ProfileSubmitFailure(failure?.message ?? 'Gagal mendaftar'));
        return;
      }

      // 2. Login to get the active session
      final loginResult = await loginUseCase(event.email, event.password);
      
      if (loginResult.isLeft()) {
        final failure = loginResult.fold((l) => l, (r) => null);
        emit(ProfileSubmitFailure(failure?.message ?? 'Gagal login setelah pendaftaran'));
        return;
      }
    }

    // 3. Save profile to the database
    final result = await setupProfileUseCase(event.profile);
    result.fold(
      (failure) => emit(ProfileSubmitFailure(failure.message)),
      (_) => emit(ProfileSubmitSuccess()),
    );
  }
}
