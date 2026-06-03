import '../../domain/entities/consultation_room_entity.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/repositories/inbox_repository.dart';
import '../datasources/inbox_remote_data_source.dart';

class InboxRepositoryImpl implements InboxRepository {
  final InboxRemoteDataSource remoteDataSource;
  InboxRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<ConsultationRoomEntity>> getConsultationRooms(String currentUserId) =>
      remoteDataSource.getConsultationRooms(currentUserId);

  @override
  Future<List<ChatMessageEntity>> getChatMessages(String roomId) =>
      remoteDataSource.getChatMessages(roomId);

  @override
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
  }) =>
      remoteDataSource.sendMessage(
        roomId: roomId,
        senderId: senderId,
        message: message,
        replyToId: replyToId,
        replyToMessage: replyToMessage,
        replyToSenderId: replyToSenderId,
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentType,
        attachmentName: attachmentName,
      );

  @override
  Future<ChatMessageEntity> editMessage({
    required String roomId,
    required String messageId,
    required String newMessage,
  }) =>
      remoteDataSource.editMessage(
        roomId: roomId,
        messageId: messageId,
        newMessage: newMessage,
      );

  @override
  Future<void> markMessagesAsRead(String roomId, String currentUserId) =>
      remoteDataSource.markMessagesAsRead(roomId, currentUserId);
      
  @override
  Stream<List<ChatMessageEntity>> streamChatMessages(String roomId) =>
      remoteDataSource.streamChatMessages(roomId);
      
  @override
  Future<ConsultationRoomEntity> getOrCreateRoom({
    required String clientId,
    required String professionalId,
    required String projectId,
  }) =>
      remoteDataSource.getOrCreateRoom(
        clientId: clientId,
        professionalId: professionalId,
        projectId: projectId,
      );
}
