import 'package:buildmatch_mobile/features/setting/domain/entities/setting_user_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:buildmatch_mobile/services/push_notification_service.dart';
import '../../domain/usecases/get_user_profile_usecase.dart';
import '../../domain/usecases/update_user_profile_usecase.dart';
import 'setting_event.dart';
import 'setting_state.dart';

class SettingBloc extends Bloc<SettingEvent, SettingState> {
  final GetUserProfileUseCase getUserProfileUseCase;
  final UpdateUserProfileUseCase updateUserProfileUseCase;

  SettingBloc({
    required this.getUserProfileUseCase,
    required this.updateUserProfileUseCase,
  }) : super(const SettingInitial()) {
    on<LoadUserProfileEvent>(_onLoadUserProfile);
    on<UpdateUserProfileEvent>(_onUpdateUserProfile);
    on<ToggleNotificationEvent>(_onToggleNotification);
  }

  Future<void> _onLoadUserProfile(
    LoadUserProfileEvent event,
    Emitter<SettingState> emit,
  ) async {
    final notifEnabled = PushNotificationService.isInitialized 
        ? (OneSignal.Notifications.permission && (OneSignal.User.pushSubscription.optedIn == true))
        : false;

    // 1. Get cached profile and emit immediately
    final cachedResult = getUserProfileUseCase.getCached();
    SettingUserEntity? cachedUser;
    
    if (cachedResult != null) {
      cachedResult.fold(
        (_) {},
        (user) {
          cachedUser = user;
          emit(SettingLoaded(
            user: user,
            notificationEnabled: notifEnabled,
          ));
        },
      );
    }

    // 2. Only show loading spinner if cache is not available
    if (cachedUser == null) {
      emit(const SettingLoading());
    }

    // 3. Fetch from remote/repository
    final result = await getUserProfileUseCase();

    result.fold(
      (failure) {
        // If fetch failed but we have a cached user, keep showing the cached user.
        if (cachedUser == null) {
          emit(SettingError(message: failure.message));
        }
      },
      (user) {
        emit(SettingLoaded(
          user: user,
          notificationEnabled: PushNotificationService.isInitialized 
              ? (OneSignal.Notifications.permission && (OneSignal.User.pushSubscription.optedIn == true))
              : false,
        ));
      },
    );
  }

  Future<void> _onUpdateUserProfile(
    UpdateUserProfileEvent event,
    Emitter<SettingState> emit,
  ) async {
    // Keep the current user for the loading state
    final currentState = state;
    SettingLoaded? loadedState;

    if (currentState is SettingLoaded) {
      loadedState = currentState;
    } else if (currentState is SettingUpdateError) {
      loadedState = SettingLoaded(user: currentState.user);
    } else if (currentState is SettingUpdateSuccess) {
      loadedState = SettingLoaded(user: currentState.user);
    }

    if (loadedState == null) return;

    emit(SettingUpdateLoading(user: loadedState.user));

    final result = await updateUserProfileUseCase(
      fullName: event.fullName,
      phoneNumber: event.phoneNumber,
      address: event.address,
    );

    result.fold(
      (failure) => emit(
        SettingUpdateError(user: loadedState!.user, message: failure.message),
      ),
      (updatedUser) => emit(SettingUpdateSuccess(user: updatedUser)),
    );
  }

  Future<void> _onToggleNotification(
    ToggleNotificationEvent event,
    Emitter<SettingState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SettingLoaded) return;

    if (!PushNotificationService.isInitialized) {
      emit(currentState.copyWith(notificationEnabled: false));
      return;
    }

    if (event.isEnabled) {
      final hasPermission = OneSignal.Notifications.permission;
      if (hasPermission) {
        OneSignal.User.pushSubscription.optIn();
        emit(currentState.copyWith(notificationEnabled: true));
      } else {
        // Check if we can request permission (meaning not permanently denied)
        final canRequest = await OneSignal.Notifications.canRequest();
        if (canRequest) {
          final granted = await OneSignal.Notifications.requestPermission(true);
          if (granted) {
            OneSignal.User.pushSubscription.optIn();
            emit(currentState.copyWith(notificationEnabled: true));
          } else {
            emit(currentState.copyWith(notificationEnabled: false));
          }
        } else {
          // Permanently denied - open settings
          await openAppSettings();
          emit(currentState.copyWith(notificationEnabled: false));
        }
      }
    } else {
      OneSignal.User.pushSubscription.optOut();
      emit(currentState.copyWith(notificationEnabled: false));
    }
  }
}
