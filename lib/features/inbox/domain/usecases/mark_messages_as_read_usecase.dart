import '../repositories/inbox_repository.dart';

class MarkMessagesAsReadUseCase {
  final InboxRepository repository;
  MarkMessagesAsReadUseCase(this.repository);

  Future<void> call(String roomId, String currentUserId) {
    return repository.markMessagesAsRead(roomId, currentUserId);
  }
}
