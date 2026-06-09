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
  final double? latitude;
  final double? longitude;
  final String? uploadAddress;

  const SaveMilestoneProof({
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
  List<Object> get props => [milestoneId, evidencePhotos, reportNote, completionPercentage, projectId ?? '', latitude ?? 0, longitude ?? 0, uploadAddress ?? ''];
}

class MarkMilestoneRevisionCompleted extends MilestoneContractorEvent {
  final String revisionMilestoneId;
  final String parentMilestoneId;
  final String? projectId;

  const MarkMilestoneRevisionCompleted({
    required this.revisionMilestoneId,
    required this.parentMilestoneId,
    required this.projectId,
  });

  @override
  List<Object> get props => [revisionMilestoneId, parentMilestoneId, projectId ?? ''];
}

class MarkProgressRevisionCompleted extends MilestoneContractorEvent {
  final String revisionProgressId;
  final String parentProgressId;
  final String? projectId;

  const MarkProgressRevisionCompleted({
    required this.revisionProgressId,
    required this.parentProgressId,
    required this.projectId,
  });

  @override
  List<Object> get props => [revisionProgressId, parentProgressId, projectId ?? ''];
}
