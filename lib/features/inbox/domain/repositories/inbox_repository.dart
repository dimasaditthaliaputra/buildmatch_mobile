import '../entities/consultation_room_entity.dart';
import '../entities/chat_message_entity.dart';

abstract class InboxRepository {
  Future<List<ConsultationRoomEntity>> getConsultationRooms(String currentUserId);

  /// Loads [limit] messages before [beforeCursor] (exclusive). If null, loads latest.
  Future<List<ChatMessageEntity>> getPagedChatMessages(
    String roomId, {
    required int limit,
    DateTime? beforeCursor,
  });

  Future<ChatMessageEntity> sendMessage({
    required String roomId,
    required String senderId,
    required String message,
    String? replyToId,
    String? replyToMessage,
    String? replyToSenderId,
    String? attachmentUrl,
    String? attachmentType,
    String? attachmentName,
  });
  Future<ChatMessageEntity> editMessage({
    required String roomId,
    required String messageId,
    required String newMessage,
  });
  Future<void> markMessagesAsRead(String roomId, String currentUserId);

  Stream<List<ChatMessageEntity>> streamChatMessages(String roomId);
  Future<ConsultationRoomEntity> getOrCreateRoom({
    required String clientId,
    required String professionalId,
    required String projectId,
  });
}
