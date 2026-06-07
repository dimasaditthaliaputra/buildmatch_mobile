import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'client_project_detail_event.dart';
import 'client_project_detail_state.dart';
import '../../domain/usecases/get_client_project_detail_usecase.dart';

class ClientProjectDetailBloc extends Bloc<ClientProjectDetailEvent, ClientProjectDetailState> {
  final GetClientProjectDetailUseCase getDetailUseCase;

  ClientProjectDetailBloc({required this.getDetailUseCase}) : super(const ClientProjectDetailState()) {
    on<LoadClientProjectDetail>((event, emit) async {
      emit(state.copyWith(isLoading: true));
      
      try {
        final detail = await getDetailUseCase(event.projectId);
        emit(state.copyWith(isLoading: false, project: detail));
      } catch (e, stackTrace) {
        developer.log(
          'Error loading project detail',
          error: e,
          stackTrace: stackTrace,
          name: 'ClientProjectDetailBloc',
        );
        emit(state.copyWith(isLoading: false, error: e.toString()));
      }
    });
  }
}
