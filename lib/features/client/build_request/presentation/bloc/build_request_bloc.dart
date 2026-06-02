import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/submit_build_request_usecase.dart';
import 'build_request_event.dart';
import 'build_request_state.dart';

class BuildRequestBloc extends Bloc<BuildRequestEvent, BuildRequestState> {
  final SubmitBuildRequestUseCase submitUseCase;

  BuildRequestBloc({required this.submitUseCase})
      : super(BuildRequestInitial()) {
    on<SubmitBuildRequestEvent>(_onSubmit);
    on<SaveDraftBuildRequestEvent>(_onSaveDraft);
  }

  Future<void> _onSubmit(
    SubmitBuildRequestEvent event,
    Emitter<BuildRequestState> emit,
  ) async {
    emit(BuildRequestSubmitting());
    try {
      await submitUseCase.execute(event.entity);
      emit(BuildRequestSuccess());
    } catch (e) {
      emit(BuildRequestFailure('Terjadi kesalahan'));
    }
  }

  Future<void> _onSaveDraft(
    SaveDraftBuildRequestEvent event,
    Emitter<BuildRequestState> emit,
  ) async {
    emit(BuildRequestDraftSaving());
    try {
      await Future.delayed(const Duration(seconds: 1));
      emit(BuildRequestDraftSaved());
    } catch (e) {
      emit(BuildRequestFailure('Terjadi kesalahan'));
    }
  }
}
