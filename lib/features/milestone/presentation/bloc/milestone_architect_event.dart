import 'package:equatable/equatable.dart';

abstract class MilestoneArchitectEvent extends Equatable {
  const MilestoneArchitectEvent();

  @override
  List<Object> get props => [];
}

class LoadMilestoneArchitectData extends MilestoneArchitectEvent {
  final String? projectId;
  const LoadMilestoneArchitectData({this.projectId});

  @override
  List<Object> get props => [projectId ?? ''];
}

class SaveMilestoneProofArchitect extends MilestoneArchitectEvent {
  final String milestoneId;
  final List<String> evidencePhotos;
  final String reportNote;
  final double completionPercentage;
  final String? projectId;

  const SaveMilestoneProofArchitect({
    required this.milestoneId,
    required this.evidencePhotos,
    required this.reportNote,
    required this.completionPercentage,
    this.projectId,
  });

  @override
  List<Object> get props => [
        milestoneId,
        evidencePhotos,
        reportNote,
        completionPercentage,
        projectId ?? '',
      ];
}
