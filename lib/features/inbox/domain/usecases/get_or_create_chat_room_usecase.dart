import '../entities/consultation_room_entity.dart';
import '../repositories/inbox_repository.dart';

class GetOrCreateChatRoomUseCase {
  final InboxRepository repository;
  GetOrCreateChatRoomUseCase(this.repository);

  Future<ConsultationRoomEntity> call({
    required String clientId,
    required String professionalId,
    required String projectId,
  }) {
    return repository.getOrCreateRoom(
      clientId: clientId,
      professionalId: professionalId,
      projectId: projectId,
    );
  }
}
