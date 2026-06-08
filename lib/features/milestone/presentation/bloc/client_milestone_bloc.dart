import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_client_milestones_usecase.dart';
import '../../../client/project/domain/usecases/get_client_project_detail_usecase.dart';
import 'client_milestone_event.dart';
import 'client_milestone_state.dart';

class ClientMilestoneBloc
    extends Bloc<ClientMilestoneEvent, ClientMilestoneState> {
  final GetClientMilestonesUseCase getMilestonesUseCase;
  final GetClientProjectDetailUseCase getProjectDetailUseCase;

  ClientMilestoneBloc({
    required this.getMilestonesUseCase,
    required this.getProjectDetailUseCase,
  }) : super(ClientMilestoneInitial()) {
    on<LoadClientMilestones>((event, emit) async {
      emit(ClientMilestoneLoading());
      try {
        final milestones = await getMilestonesUseCase(
          projectId: event.projectId,
        );
        final projectDetail = await getProjectDetailUseCase(
          event.projectId,
        );
        emit(
          ClientMilestoneLoaded(
            milestones: milestones,
            projectId: event.projectId,
            projectDetail: projectDetail,
          ),
        );
      } catch (e) {
        emit(ClientMilestoneError(message: e.toString()));
      }
    });
  }
}
