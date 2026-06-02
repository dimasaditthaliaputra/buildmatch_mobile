import 'package:equatable/equatable.dart';
import '../../domain/entities/client_project_entity.dart';

abstract class ClientProjectState extends Equatable {
  const ClientProjectState();

  @override
  List<Object?> get props => [];
}

class ClientProjectInitial extends ClientProjectState {}

class ClientProjectLoading extends ClientProjectState {}

class ClientProjectLoaded extends ClientProjectState {
  final List<ClientProjectEntity> projects;
  final List<ClientProjectEntity> filteredProjects;
  final int currentTab;
  final String searchQuery;
  final String filterCategory; // 'Semua', 'Design', 'Pembangunan'

  const ClientProjectLoaded({
    required this.projects,
    required this.filteredProjects,
    required this.currentTab,
    this.searchQuery = '',
    this.filterCategory = 'Semua',
  });

  ClientProjectLoaded copyWith({
    List<ClientProjectEntity>? projects,
    List<ClientProjectEntity>? filteredProjects,
    int? currentTab,
    String? searchQuery,
    String? filterCategory,
  }) {
    return ClientProjectLoaded(
      projects: projects ?? this.projects,
      filteredProjects: filteredProjects ?? this.filteredProjects,
      currentTab: currentTab ?? this.currentTab,
      searchQuery: searchQuery ?? this.searchQuery,
      filterCategory: filterCategory ?? this.filterCategory,
    );
  }

  @override
  List<Object?> get props =>
      [projects, filteredProjects, currentTab, searchQuery, filterCategory];
}

class ClientProjectError extends ClientProjectState {
  final String message;

  const ClientProjectError({required this.message});

  @override
  List<Object?> get props => [message];
}
