import 'package:equatable/equatable.dart';
import '../../domain/entities/chat_message_entity.dart';

abstract class ChatRoomState extends Equatable {
  const ChatRoomState();
  @override
  List<Object?> get props => [];
}

class ChatRoomInitial extends ChatRoomState {}

/// Shown only on the very first load (no local data yet).
class ChatRoomLoading extends ChatRoomState {}

class ChatRoomLoaded extends ChatRoomState {
  final List<ChatMessageEntity> messages;
  final bool isSending;
  final bool isLoadingMore;   // "load older messages" in progress
  final bool hasMore;         // whether there are older pages to load
  final ChatMessageEntity? replyingTo;
  final ChatMessageEntity? editingMessage;
  final bool isRealtimeConnected;
  final String? uploadProgress;

  const ChatRoomLoaded(
    this.messages, {
    this.isSending = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.replyingTo,
    this.editingMessage,
    this.isRealtimeConnected = true,
    this.uploadProgress,
  });

  @override
  List<Object?> get props => [
        messages,
        isSending,
        isLoadingMore,
        hasMore,
        replyingTo,
        editingMessage,
        isRealtimeConnected,
        uploadProgress,
      ];

  ChatRoomLoaded copyWith({
    List<ChatMessageEntity>? messages,
    bool? isSending,
    bool? isLoadingMore,
    bool? hasMore,
    ChatMessageEntity? replyingTo,
    bool clearReply = false,
    ChatMessageEntity? editingMessage,
    bool clearEditing = false,
    bool? isRealtimeConnected,
    String? uploadProgress,
    bool clearProgress = false,
  }) {
    return ChatRoomLoaded(
      messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      replyingTo: clearReply ? null : (replyingTo ?? this.replyingTo),
      editingMessage: clearEditing ? null : (editingMessage ?? this.editingMessage),
      isRealtimeConnected: isRealtimeConnected ?? this.isRealtimeConnected,
      uploadProgress: clearProgress ? null : (uploadProgress ?? this.uploadProgress),
    );
  }
}

class ChatRoomError extends ChatRoomState {
  final String message;
  const ChatRoomError(this.message);
  @override
  List<Object?> get props => [message];
}
