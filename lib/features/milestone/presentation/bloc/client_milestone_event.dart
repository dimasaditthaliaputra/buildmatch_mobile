import 'package:equatable/equatable.dart';

abstract class ClientMilestoneEvent extends Equatable {
  const ClientMilestoneEvent();

  @override
  List<Object?> get props => [];
}

class LoadClientMilestones extends ClientMilestoneEvent {
  final String projectId;

  const LoadClientMilestones({required this.projectId});

  @override
  List<Object?> get props => [projectId];
}
