import 'package:equatable/equatable.dart';
import '../../domain/entities/client_milestone_entity.dart';
import '../../../client/project/domain/entities/client_project_detail_entity.dart';

abstract class ClientMilestoneState extends Equatable {
  const ClientMilestoneState();

  @override
  List<Object?> get props => [];
}

class ClientMilestoneInitial extends ClientMilestoneState {}

class ClientMilestoneLoading extends ClientMilestoneState {}

class ClientMilestoneLoaded extends ClientMilestoneState {
  final List<ClientMilestoneEntity> milestones;
  final String projectId;
  final ClientProjectDetailEntity projectDetail;

  const ClientMilestoneLoaded({
    required this.milestones,
    required this.projectId,
    required this.projectDetail,
  });

  @override
  List<Object?> get props => [milestones, projectId, projectDetail];
}

class ClientMilestoneError extends ClientMilestoneState {
  final String message;

  const ClientMilestoneError({required this.message});

  @override
  List<Object?> get props => [message];
}
