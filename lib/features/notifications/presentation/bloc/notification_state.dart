import 'package:equatable/equatable.dart';
import '../../domain/entities/notification_entity.dart';

abstract class NotificationState extends Equatable {
  const NotificationState();

  @override
  List<Object?> get props => [];
}

class NotificationInitial extends NotificationState {}

class NotificationLoading extends NotificationState {}

class NotificationLoaded extends NotificationState {
  final List<NotificationEntity> notifications;
  final int unreadCount;
  final int unreadChatCount;

  const NotificationLoaded({
    required this.notifications,
    this.unreadCount = 0,
    this.unreadChatCount = 0,
  });

  bool get hasUnread => unreadCount > 0;
  bool get hasUnreadChat => unreadChatCount > 0;

  NotificationLoaded copyWith({
    List<NotificationEntity>? notifications,
    int? unreadCount,
    int? unreadChatCount,
  }) {
    return NotificationLoaded(
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      unreadChatCount: unreadChatCount ?? this.unreadChatCount,
    );
  }

  @override
  List<Object?> get props => [notifications, unreadCount, unreadChatCount];
}

class NotificationError extends NotificationState {
  final String message;

  const NotificationError({required this.message});

  @override
  List<Object?> get props => [message];
}
