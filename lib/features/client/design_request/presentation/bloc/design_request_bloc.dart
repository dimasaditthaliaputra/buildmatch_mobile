import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/submit_design_request_usecase.dart';
import 'design_request_event.dart';
import 'design_request_state.dart';

class DesignRequestBloc extends Bloc<DesignRequestEvent, DesignRequestState> {
  final SubmitDesignRequestUseCase submitDesignRequestUseCase;

  DesignRequestBloc({required this.submitDesignRequestUseCase})
      : super(DesignRequestInitial()) {
    on<SubmitDesignRequestEvent>(_onSubmitDesignRequest);
  }

  Future<void> _onSubmitDesignRequest(
    SubmitDesignRequestEvent event,
    Emitter<DesignRequestState> emit,
  ) async {
    emit(DesignRequestLoading());
    final result = await submitDesignRequestUseCase(event.request);
    result.fold(
      (failure) => emit(DesignRequestFailure(failure.message)),
      (_) => emit(DesignRequestSuccess()),
    );
  }
}
