import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_client_milestones_usecase.dart';
import 'client_milestone_event.dart';
import 'client_milestone_state.dart';

class ClientMilestoneBloc
    extends Bloc<ClientMilestoneEvent, ClientMilestoneState> {
  final GetClientMilestonesUseCase getMilestonesUseCase;

  ClientMilestoneBloc({required this.getMilestonesUseCase})
      : super(ClientMilestoneInitial()) {
    on<LoadClientMilestones>((event, emit) async {
      emit(ClientMilestoneLoading());
      try {
        final milestones = await getMilestonesUseCase(
          projectId: event.projectId,
        );
        emit(
          ClientMilestoneLoaded(
            milestones: milestones,
            projectId: event.projectId,
          ),
        );
      } catch (e) {
        emit(ClientMilestoneError(message: e.toString()));
      }
    });
  }
}
