import 'package:buildmatch_mobile/features/milestone/domain/usecases/get_architect_milestones_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/domain/usecases/save_milestone_proof_architect_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/domain/usecases/mark_milestone_revision_completed_architect_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/domain/usecases/mark_progress_revision_completed_architect_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/bloc/milestone_architect_event.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/bloc/milestone_architect_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MilestoneArchitectBloc
    extends Bloc<MilestoneArchitectEvent, MilestoneArchitectState> {
  final GetArchitectMilestonesUseCase getMilestonesUseCase;
  final SaveMilestoneProofArchitectUseCase saveMilestoneProofUseCase;
  final MarkMilestoneRevisionCompletedArchitectUseCase markMilestoneRevisionCompletedUseCase;
  final MarkProgressRevisionCompletedArchitectUseCase markProgressRevisionCompletedUseCase;

  MilestoneArchitectBloc({
    required this.getMilestonesUseCase,
    required this.saveMilestoneProofUseCase,
    required this.markMilestoneRevisionCompletedUseCase,
    required this.markProgressRevisionCompletedUseCase,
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
          latitude: event.latitude,
          longitude: event.longitude,
          uploadAddress: event.uploadAddress,
        );
        // Reload milestones to reflect the updated proof
        add(LoadMilestoneArchitectData(projectId: event.projectId));
      } catch (e) {
        emit(MilestoneArchitectError(message: 'Gagal menyimpan bukti: $e'));
      }
    });

    on<MarkMilestoneRevisionCompletedArchitect>((event, emit) async {
      try {
        await markMilestoneRevisionCompletedUseCase(
          event.revisionMilestoneId,
          event.parentMilestoneId,
        );
        add(LoadMilestoneArchitectData(projectId: event.projectId));
      } catch (e) {
        emit(MilestoneArchitectError(message: 'Gagal menandai revisi selesai: $e'));
      }
    });

    on<MarkProgressRevisionCompletedArchitect>((event, emit) async {
      try {
        await markProgressRevisionCompletedUseCase(
          event.revisionProgressId,
          event.parentProgressId,
        );
        add(LoadMilestoneArchitectData(projectId: event.projectId));
      } catch (e) {
        emit(MilestoneArchitectError(message: 'Gagal menandai revisi progress selesai: $e'));
      }
    });
  }
}
