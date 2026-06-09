import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_milestones_contractor_usecase.dart';
import '../../domain/usecases/save_milestone_proof_contractor_usecase.dart';
import '../../domain/usecases/mark_milestone_revision_completed_contractor_usecase.dart';
import '../../domain/usecases/mark_progress_revision_completed_contractor_usecase.dart';
import 'milestone_contractor_event.dart';
import 'milestone_contractor_state.dart';

class MilestoneContractorBloc
    extends Bloc<MilestoneContractorEvent, MilestoneContractorState> {
  final GetMilestonesUseCase getMilestonesUseCase;
  final SaveMilestoneProofContractorUseCase saveMilestoneProofUseCase;
  final MarkMilestoneRevisionCompletedUseCase markMilestoneRevisionCompletedUseCase;
  final MarkProgressRevisionCompletedUseCase markProgressRevisionCompletedUseCase;

  MilestoneContractorBloc({
    required this.getMilestonesUseCase,
    required this.saveMilestoneProofUseCase,
    required this.markMilestoneRevisionCompletedUseCase,
    required this.markProgressRevisionCompletedUseCase,
  }) : super(MilestoneContractorInitial()) {
    on<LoadMilestoneContractorData>((event, emit) async {
      emit(MilestoneContractorLoading());
      try {
        final milestones = await getMilestonesUseCase(projectId: event.projectId);
        emit(MilestoneContractorLoaded(milestones: milestones));
      } catch (e) {
        emit(MilestoneContractorError(message: e.toString()));
      }
    });

    on<SaveMilestoneProof>((event, emit) async {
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
        add(LoadMilestoneContractorData(projectId: event.projectId));
      } catch (e) {
        emit(MilestoneContractorError(message: 'Gagal menyimpan bukti: $e'));
      }
    });

    on<MarkMilestoneRevisionCompleted>((event, emit) async {
      try {
        await markMilestoneRevisionCompletedUseCase(
          event.revisionMilestoneId,
          event.parentMilestoneId,
        );
        add(LoadMilestoneContractorData(projectId: event.projectId));
      } catch (e) {
        emit(MilestoneContractorError(message: 'Gagal menandai revisi selesai: $e'));
      }
    });

    on<MarkProgressRevisionCompleted>((event, emit) async {
      try {
        await markProgressRevisionCompletedUseCase(
          event.revisionProgressId,
          event.parentProgressId,
        );
        add(LoadMilestoneContractorData(projectId: event.projectId));
      } catch (e) {
        emit(MilestoneContractorError(message: 'Gagal menandai revisi progress selesai: $e'));
      }
    });
  }
}
