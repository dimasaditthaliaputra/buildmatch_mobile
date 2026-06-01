import 'package:equatable/equatable.dart';

abstract class ClientProjectDetailEvent extends Equatable {
  const ClientProjectDetailEvent();

  @override
  List<Object?> get props => [];
}

class LoadClientProjectDetail extends ClientProjectDetailEvent {
  final String projectId;

  const LoadClientProjectDetail(this.projectId);

  @override
  List<Object?> get props => [projectId];
}
