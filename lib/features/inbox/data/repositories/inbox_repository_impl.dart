import '../../domain/entities/consultation_room_entity.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/repositories/inbox_repository.dart';
import '../datasources/inbox_remote_data_source.dart';
import '../datasources/inbox_local_data_source.dart';

class InboxRepositoryImpl implements InboxRepository {
  final InboxRemoteDataSource remoteDataSource;
  final InboxLocalDataSource localDataSource;

  InboxRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  // ── Consultation Rooms ────────────────────────────────────

  @override
  Future<List<ConsultationRoomEntity>> getConsultationRooms(String currentUserId) async {
    try {
      final remoteRooms = await remoteDataSource.getConsultationRooms(currentUserId);
      localDataSource
          .saveConsultationRooms(currentUserId, remoteRooms)
          .catchError((_) {});
      return remoteRooms;
    } catch (_) {
      final localRooms = await localDataSource.getConsultationRooms(currentUserId);
      if (localRooms.isNotEmpty) return localRooms;
      rethrow;
    }
  }

  // ── Paged Messages (Offline-First) ────────────────────────

  @override
  Future<List<ChatMessageEntity>> getPagedChatMessages(
    String roomId, {
    required int limit,
    DateTime? beforeCursor,
  }) async {
    // 1. Read from local first (instant)
    final local = await localDataSource.getPagedMessages(
      roomId,
      limit: limit,
      beforeCursor: beforeCursor,
    );

    // If local has enough data, return it immediately without going to network
    // (network sync happens via streamChatMessages).
    if (local.isNotEmpty) return local;

    // 2. If local is empty (first open or cleared cache), fetch from remote
    try {
      final remote = await remoteDataSource.getPagedChatMessages(
        roomId,
        limit: limit,
        beforeCursor: beforeCursor,
      );
      if (remote.isNotEmpty) {
        await localDataSource.upsertMessages(roomId, remote);
      }
      return remote;
    } catch (_) {
      return local; // still return whatever local has
    }
  }

  // ── Send & Edit ───────────────────────────────────────────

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
  }) async {
    final sent = await remoteDataSource.sendMessage(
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
    // Persist locally (fire-and-forget)
    localDataSource.upsertSingleMessage(roomId, sent).catchError((_) {});
    return sent;
  }

  @override
  Future<ChatMessageEntity> editMessage({
    required String roomId,
    required String messageId,
    required String newMessage,
  }) async {
    final edited = await remoteDataSource.editMessage(
      roomId: roomId,
      messageId: messageId,
      newMessage: newMessage,
    );
    localDataSource.upsertSingleMessage(roomId, edited).catchError((_) {});
    return edited;
  }

  // ── Read Receipt ──────────────────────────────────────────

  @override
  Future<void> markMessagesAsRead(String roomId, String currentUserId) =>
      remoteDataSource.markMessagesAsRead(roomId, currentUserId);

  // ── Realtime Stream (Supabase → Local → Bloc) ─────────────

  @override
  Stream<List<ChatMessageEntity>> streamChatMessages(String roomId) {
    return remoteDataSource.streamChatMessages(roomId).map((remoteMessages) {
      // Write through to local (non-blocking)
      if (remoteMessages.isNotEmpty) {
        localDataSource.upsertMessages(roomId, remoteMessages).catchError((_) {});
      }
      return remoteMessages;
    });
  }

  // ── Room Creation ─────────────────────────────────────────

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
