import '../entities/build_request_entity.dart';

abstract class BuildRequestRepository {
  Future<void> submitBuildRequest(BuildRequestEntity entity);
}
