import 'package:equatable/equatable.dart';
import '../../domain/entities/milestone_entity.dart';

abstract class MilestoneArchitectState extends Equatable {
  const MilestoneArchitectState();

  @override
  List<Object> get props => [];
}

class MilestoneArchitectInitial extends MilestoneArchitectState {}

class MilestoneArchitectLoading extends MilestoneArchitectState {}

class MilestoneArchitectLoaded extends MilestoneArchitectState {
  final List<MilestoneEntity> milestones;

  const MilestoneArchitectLoaded({required this.milestones});

  @override
  List<Object> get props => [milestones];
}

class MilestoneArchitectError extends MilestoneArchitectState {
  final String message;

  const MilestoneArchitectError({required this.message});

  @override
  List<Object> get props => [message];
}
