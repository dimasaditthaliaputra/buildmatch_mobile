import '../../domain/entities/build_request_entity.dart';

abstract class BuildRequestEvent {}

class SubmitBuildRequestEvent extends BuildRequestEvent {
  final BuildRequestEntity entity;
  SubmitBuildRequestEvent(this.entity);
}

class SaveDraftBuildRequestEvent extends BuildRequestEvent {
  final BuildRequestEntity entity;
  SaveDraftBuildRequestEvent(this.entity);
}
