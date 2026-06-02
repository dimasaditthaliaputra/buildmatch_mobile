import 'package:buildmatch_mobile/features/milestone/domain/usecases/get_architect_milestones_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/bloc/milestone_architect_event.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/bloc/milestone_architect_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';


class MilestoneArchitectBloc
    extends Bloc<MilestoneArchitectEvent, MilestoneArchitectState> {
  final GetArchitectMilestonesUseCase getMilestonesUseCase;

  MilestoneArchitectBloc({required this.getMilestonesUseCase})
    : super(MilestoneArchitectInitial()) {
    on<LoadMilestoneArchitectData>((event, emit) async {
      emit(MilestoneArchitectLoading());
      try {
        final milestones = await getMilestonesUseCase(projectId: event.projectId);
        emit(MilestoneArchitectLoaded(milestones: milestones));
      } catch (e) {
        emit(MilestoneArchitectError(message: e.toString()));
      }
    });
  }
}
