import 'package:equatable/equatable.dart';
import '../../domain/entities/client_project_detail_entity.dart';

class ClientProjectDetailState extends Equatable {
  final bool isLoading;
  final ClientProjectDetailEntity? project;
  final String? error;

  const ClientProjectDetailState({
    this.isLoading = false,
    this.project,
    this.error,
  });

  ClientProjectDetailState copyWith({
    bool? isLoading,
    ClientProjectDetailEntity? project,
    String? error,
  }) {
    return ClientProjectDetailState(
      isLoading: isLoading ?? this.isLoading,
      project: project ?? this.project,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [isLoading, project, error];
}
