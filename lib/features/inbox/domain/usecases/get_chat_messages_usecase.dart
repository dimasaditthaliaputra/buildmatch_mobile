import '../entities/chat_message_entity.dart';
import '../repositories/inbox_repository.dart';

/// Returns the first page of messages (latest [limit] messages).
/// For older pages, pass [beforeCursor] = createdAt of the oldest visible message.
class GetChatMessagesUseCase {
  final InboxRepository repository;
  GetChatMessagesUseCase(this.repository);

  Future<List<ChatMessageEntity>> call(
    String roomId, {
    int limit = 20,
    DateTime? beforeCursor,
  }) {
    return repository.getPagedChatMessages(
      roomId,
      limit: limit,
      beforeCursor: beforeCursor,
    );
  }
}

class StreamChatMessagesUseCase {
  final InboxRepository repository;
  StreamChatMessagesUseCase(this.repository);

  Stream<List<ChatMessageEntity>> call(String roomId) {
    return repository.streamChatMessages(roomId);
  }
}
