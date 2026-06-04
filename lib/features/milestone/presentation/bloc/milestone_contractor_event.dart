import 'package:equatable/equatable.dart';

abstract class MilestoneContractorEvent extends Equatable {
  const MilestoneContractorEvent();

  @override
  List<Object> get props => [];
}

class LoadMilestoneContractorData extends MilestoneContractorEvent {
  final String? projectId;
  const LoadMilestoneContractorData({this.projectId});

  @override
  List<Object> get props => [projectId ?? ''];
}

class SaveMilestoneProof extends MilestoneContractorEvent {
  final String milestoneId;
  final List<String> evidencePhotos;
  final String reportNote;
  final double completionPercentage;
  final String? projectId;

  const SaveMilestoneProof({
    required this.milestoneId,
    required this.evidencePhotos,
    required this.reportNote,
    required this.completionPercentage,
    this.projectId,
  });

  @override
  List<Object> get props => [milestoneId, evidencePhotos, reportNote, completionPercentage, projectId ?? ''];
}
