import '../entities/build_request_entity.dart';
import '../repositories/build_request_repository.dart';

class SubmitBuildRequestUseCase {
  final BuildRequestRepository repository;

  SubmitBuildRequestUseCase(this.repository);

  Future<void> execute(BuildRequestEntity entity) {
    return repository.submitBuildRequest(entity);
  }
}
