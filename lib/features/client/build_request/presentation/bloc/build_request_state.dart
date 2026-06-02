abstract class BuildRequestState {}

class BuildRequestInitial extends BuildRequestState {}

class BuildRequestLoading extends BuildRequestState {}

class BuildRequestDraftSaving extends BuildRequestState {}

class BuildRequestDraftSaved extends BuildRequestState {}

class BuildRequestSubmitting extends BuildRequestState {}

class BuildRequestSuccess extends BuildRequestState {}

class BuildRequestFailure extends BuildRequestState {
  final String message;
  BuildRequestFailure(this.message);
}
