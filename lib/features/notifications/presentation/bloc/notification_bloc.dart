import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/repositories/notification_repository.dart';
import 'notification_event.dart';
import 'notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationRepository repository;
  StreamSubscription? _notificationStreamSub;
  RealtimeChannel? _chatRealtimeChannel;

  NotificationBloc({required this.repository}) : super(NotificationInitial()) {
    on<GetNotificationsEvent>(_onGetNotifications);
    on<StreamNotificationsStarted>(_onStreamStarted);
    on<NotificationsStreamUpdated>(_onStreamUpdated);
    on<MarkNotificationReadEvent>(_onMarkRead);
    on<MarkAllReadEvent>(_onMarkAllRead);
    on<RefreshUnreadCountEvent>(_onRefreshUnreadCount);
    on<RefreshUnreadChatCountEvent>(_onRefreshUnreadChatCount);
  }

  Future<void> _onGetNotifications(
    GetNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    final result = await repository.getNotifications();
    final countResult = await repository.getUnreadCount();
    final chatCountResult = await repository.getUnreadChatCount();

    result.fold(
      (failure) => emit(NotificationError(message: failure.message)),
      (notifications) {
        final unread = countResult.fold((_) => 0, (c) => c);
        final chatUnread = chatCountResult.fold((_) => 0, (c) => c);
        emit(NotificationLoaded(
          notifications: notifications,
          unreadCount: unread,
          unreadChatCount: chatUnread,
        ));
      },
    );
  }

  Future<void> _onStreamStarted(
    StreamNotificationsStarted event,
    Emitter<NotificationState> emit,
  ) async {
    await _notificationStreamSub?.cancel();
    await _chatRealtimeChannel?.unsubscribe();

    if (state is! NotificationLoaded) emit(NotificationLoading());

    _notificationStreamSub = repository.streamNotifications().listen(
      (notifications) => add(NotificationsStreamUpdated(notifications)),
      onError: (error) {
        add(GetNotificationsEvent()); // Fallback to normal HTTP fetch on stream error
      }
    );

    final supabase = Supabase.instance.client;
    _chatRealtimeChannel = supabase.channel('realtime_chat_messages_badge');
    _chatRealtimeChannel!.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'chat_messages',
      callback: (payload) {
        add(RefreshUnreadChatCountEvent());
      },
    ).subscribe();
  }

  Future<void> _onStreamUpdated(
    NotificationsStreamUpdated event,
    Emitter<NotificationState> emit,
  ) async {
    final unreadCount = event.notifications.where((n) => !n.isRead).length;

    final chatResult = await repository.getUnreadChatCount();
    final chatCount = chatResult.fold((_) => 0, (c) => c);

    emit(NotificationLoaded(
      notifications: event.notifications,
      unreadCount: unreadCount,
      unreadChatCount: chatCount,
    ));
  }

  Future<void> _onMarkRead(
    MarkNotificationReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final result = await repository.markAsRead(event.notificationId);
    result.fold(
      (_) {},
      (_) {
        // Stream will auto-trigger update if we are streaming, but let's update local state if we aren't streaming
        if (state is NotificationLoaded) {
          final current = state as NotificationLoaded;
          final updatedNotifications = current.notifications.map((n) {
            if (n.id == event.notificationId) {
              return n.copyWith(isRead: true);
            }
            return n;
          }).toList();
          final newUnreadCount = current.unreadCount > 0 ? current.unreadCount - 1 : 0;
          emit(NotificationLoaded(
            notifications: updatedNotifications,
            unreadCount: newUnreadCount,
            unreadChatCount: current.unreadChatCount,
          ));
          add(RefreshUnreadCountEvent());
        }
      }
    );
  }

  Future<void> _onMarkAllRead(
    MarkAllReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final result = await repository.markAllAsRead();
    result.fold(
      (_) {},
      (_) {
        add(RefreshUnreadCountEvent());
      }
    );
  }

  Future<void> _onRefreshUnreadCount(
    RefreshUnreadCountEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final result = await repository.getUnreadCount();
    if (state is NotificationLoaded) {
      final current = state as NotificationLoaded;
      result.fold(
        (_) {},
        (count) => emit(current.copyWith(unreadCount: count)),
      );
    }
  }

  Future<void> _onRefreshUnreadChatCount(
    RefreshUnreadChatCountEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final result = await repository.getUnreadChatCount();
    if (state is NotificationLoaded) {
      final current = state as NotificationLoaded;
      result.fold(
        (_) {},
        (count) => emit(current.copyWith(unreadChatCount: count)),
      );
    }
  }

  @override
  Future<void> close() {
    _notificationStreamSub?.cancel();
    _chatRealtimeChannel?.unsubscribe();
    return super.close();
  }
}
