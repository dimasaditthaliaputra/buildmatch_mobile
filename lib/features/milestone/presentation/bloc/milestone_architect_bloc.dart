import 'package:buildmatch_mobile/features/milestone/domain/usecases/get_architect_milestones_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/domain/usecases/save_milestone_proof_architect_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/bloc/milestone_architect_event.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/bloc/milestone_architect_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MilestoneArchitectBloc
    extends Bloc<MilestoneArchitectEvent, MilestoneArchitectState> {
  final GetArchitectMilestonesUseCase getMilestonesUseCase;
  final SaveMilestoneProofArchitectUseCase saveMilestoneProofUseCase;

  MilestoneArchitectBloc({
    required this.getMilestonesUseCase,
    required this.saveMilestoneProofUseCase,
  }) : super(MilestoneArchitectInitial()) {
    on<LoadMilestoneArchitectData>((event, emit) async {
      emit(MilestoneArchitectLoading());
      try {
        final milestones = await getMilestonesUseCase(projectId: event.projectId);
        emit(MilestoneArchitectLoaded(milestones: milestones));
      } catch (e) {
        emit(MilestoneArchitectError(message: e.toString()));
      }
    });

    on<SaveMilestoneProofArchitect>((event, emit) async {
      try {
        await saveMilestoneProofUseCase(
          milestoneId: event.milestoneId,
          evidencePhotos: event.evidencePhotos,
          reportNote: event.reportNote,
          completionPercentage: event.completionPercentage,
        );
        // Reload milestones to reflect the updated proof
        add(LoadMilestoneArchitectData(projectId: event.projectId));
      } catch (e) {
        emit(MilestoneArchitectError(message: 'Gagal menyimpan bukti: $e'));
      }
    });
  }
}
