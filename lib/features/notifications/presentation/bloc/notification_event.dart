import 'package:equatable/equatable.dart';
import '../../domain/entities/notification_entity.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => [];
}

class GetNotificationsEvent extends NotificationEvent {}

class StreamNotificationsStarted extends NotificationEvent {}

class NotificationsStreamUpdated extends NotificationEvent {
  final List<NotificationEntity> notifications;

  const NotificationsStreamUpdated(this.notifications);

  @override
  List<Object?> get props => [notifications];
}

class MarkNotificationReadEvent extends NotificationEvent {
  final String notificationId;

  const MarkNotificationReadEvent(this.notificationId);

  @override
  List<Object?> get props => [notificationId];
}

class MarkAllReadEvent extends NotificationEvent {}

class RefreshUnreadCountEvent extends NotificationEvent {}

class RefreshUnreadChatCountEvent extends NotificationEvent {}
