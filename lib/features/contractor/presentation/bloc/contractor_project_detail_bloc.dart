import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_contractor_project_detail.dart';
import 'contractor_project_detail_event.dart';
import 'contractor_project_detail_state.dart';

class ContractorProjectDetailBloc extends Bloc<ContractorProjectDetailEvent, ContractorProjectDetailState> {
  final GetContractorProjectDetailUseCase getProjectDetail;

  ContractorProjectDetailBloc(this.getProjectDetail) : super(const ContractorProjectDetailState()) {
    on<LoadContractorProjectDetail>((event, emit) async {
      emit(state.copyWith(isLoading: true));
      final result = await getProjectDetail(event.projectId);
      result.fold(
        (failure) => emit(state.copyWith(
          isLoading: false,
          error: failure.message,
        )),
        (project) => emit(state.copyWith(
          isLoading: false,
          project: project,
          error: null,
        )),
      );
    });
  }
}
