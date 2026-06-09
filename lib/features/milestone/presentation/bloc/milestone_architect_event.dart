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
  final double? latitude;
  final double? longitude;
  final String? uploadAddress;

  const SaveMilestoneProofArchitect({
    required this.milestoneId,
    required this.evidencePhotos,
    required this.reportNote,
    required this.completionPercentage,
    this.projectId,
    this.latitude,
    this.longitude,
    this.uploadAddress,
  });

  @override
  List<Object> get props => [
        milestoneId,
        evidencePhotos,
        reportNote,
        completionPercentage,
        projectId ?? '',
        latitude ?? 0,
        longitude ?? 0,
        uploadAddress ?? '',
      ];
}

class MarkMilestoneRevisionCompletedArchitect extends MilestoneArchitectEvent {
  final String revisionMilestoneId;
  final String parentMilestoneId;
  final String? projectId;

  const MarkMilestoneRevisionCompletedArchitect({
    required this.revisionMilestoneId,
    required this.parentMilestoneId,
    required this.projectId,
  });

  @override
  List<Object> get props => [revisionMilestoneId, parentMilestoneId, projectId ?? ''];
}

class MarkProgressRevisionCompletedArchitect extends MilestoneArchitectEvent {
  final String revisionProgressId;
  final String parentProgressId;
  final String? projectId;

  const MarkProgressRevisionCompletedArchitect({
    required this.revisionProgressId,
    required this.parentProgressId,
    required this.projectId,
  });

  @override
  List<Object> get props => [revisionProgressId, parentProgressId, projectId ?? ''];
}
