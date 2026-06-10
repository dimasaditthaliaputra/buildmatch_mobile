import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_project_detail.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_detail_event.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_detail_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';



class ArchitectProjectDetailBloc extends Bloc<ArchitectProjectDetailEvent, ArchitectProjectDetailState> {
  final GetArchitectProjectDetail getProjectDetail;

  ArchitectProjectDetailBloc(this.getProjectDetail) : super(const ArchitectProjectDetailState()) {
    on<LoadArchitectProjectDetail>((event, emit) async {
      emit(state.copyWith(isLoading: true));
      try {
        final project = await getProjectDetail.execute(event.projectId);
        emit(state.copyWith(isLoading: false, project: project));
      } catch (e) {
        emit(state.copyWith(isLoading: false, error: e.toString()));
      }
    });
  }
}
