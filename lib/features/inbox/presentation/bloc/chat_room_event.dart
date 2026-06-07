import 'package:equatable/equatable.dart';
import '../../domain/entities/chat_message_entity.dart';

abstract class ChatRoomEvent extends Equatable {
  const ChatRoomEvent();
  @override
  List<Object?> get props => [];
}

class LoadChatMessagesEvent extends ChatRoomEvent {
  final String roomId;
  final String currentUserId;
  const LoadChatMessagesEvent({required this.roomId, required this.currentUserId});
  @override
  List<Object?> get props => [roomId, currentUserId];
}

/// Fired when user scrolls to top — loads the previous page.
class LoadMoreMessagesEvent extends ChatRoomEvent {}

/// Internal — fired by realtime stream with the latest full snapshot.
class UpdateChatMessagesEvent extends ChatRoomEvent {
  final List<ChatMessageEntity> messages;
  const UpdateChatMessagesEvent(this.messages);
  @override
  List<Object?> get props => [messages];
}

/// Fired when the realtime channel status changes.
class RealtimeStatusChangedEvent extends ChatRoomEvent {
  final bool isConnected;
  const RealtimeStatusChangedEvent(this.isConnected);
  @override
  List<Object?> get props => [isConnected];
}

class SendChatMessageEvent extends ChatRoomEvent {
  final String roomId;
  final String senderId;
  final String message;
  final ChatMessageEntity? replyTo;
  final String? attachmentUrl;
  final String? attachmentType;
  final String? attachmentName;

  const SendChatMessageEvent({
    required this.roomId,
    required this.senderId,
    required this.message,
    this.replyTo,
    this.attachmentUrl,
    this.attachmentType,
    this.attachmentName,
  });
  @override
  List<Object?> get props => [roomId, senderId, message, replyTo];
}

class EditChatMessageEvent extends ChatRoomEvent {
  final String roomId;
  final String messageId;
  final String newMessage;
  const EditChatMessageEvent({
    required this.roomId,
    required this.messageId,
    required this.newMessage,
  });
  @override
  List<Object?> get props => [roomId, messageId, newMessage];
}

class SetReplyMessageEvent extends ChatRoomEvent {
  final ChatMessageEntity message;
  const SetReplyMessageEvent(this.message);
  @override
  List<Object?> get props => [message];
}

class ClearReplyMessageEvent extends ChatRoomEvent {}

class SetEditingMessageEvent extends ChatRoomEvent {
  final ChatMessageEntity message;
  const SetEditingMessageEvent(this.message);
  @override
  List<Object?> get props => [message];
}

class ClearEditingMessageEvent extends ChatRoomEvent {}

class UpdateUploadProgressEvent extends ChatRoomEvent {
  final int progress;
  const UpdateUploadProgressEvent(this.progress);
  @override
  List<Object?> get props => [progress];
}

