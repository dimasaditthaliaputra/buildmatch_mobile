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
