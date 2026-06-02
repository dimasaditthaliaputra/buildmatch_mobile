import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/client_project_entity.dart';
import '../../domain/usecases/get_client_projects_usecase.dart';
import 'client_project_event.dart';
import 'client_project_state.dart';

class ClientProjectBloc extends Bloc<ClientProjectEvent, ClientProjectState> {
  final GetClientPenawaranUseCase getPenawaranUseCase;
  final GetClientAllProjectsUseCase getAllProjectsUseCase;

  // Cache so switching tabs doesn't re-fetch
  List<ClientProjectEntity> _penawaranCache = [];
  List<ClientProjectEntity> _allProjectsCache = [];

  ClientProjectBloc({
    required this.getPenawaranUseCase,
    required this.getAllProjectsUseCase,
  }) : super(ClientProjectInitial()) {
    on<LoadClientPenawaran>(_onLoadPenawaran);
    on<LoadAllClientProjects>(_onLoadAllProjects);
    on<SearchClientProjects>(_onSearchProjects);
    on<FilterClientProjects>(_onFilterProjects);
    on<SwitchProjectTab>(_onSwitchTab);
  }

  Future<void> _onLoadPenawaran(
    LoadClientPenawaran event,
    Emitter<ClientProjectState> emit,
  ) async {
    emit(ClientProjectLoading());
    try {
      _penawaranCache = await getPenawaranUseCase(event.clientId);
      emit(ClientProjectLoaded(
        projects: _penawaranCache,
        filteredProjects: _penawaranCache,
        currentTab: 1,
        searchQuery: '',
        filterCategory: 'Semua',
      ));
    } catch (e) {
      emit(ClientProjectError(message: e.toString()));
    }
  }

  Future<void> _onLoadAllProjects(
    LoadAllClientProjects event,
    Emitter<ClientProjectState> emit,
  ) async {
    emit(ClientProjectLoading());
    try {
      _allProjectsCache = await getAllProjectsUseCase(event.clientId);
      emit(ClientProjectLoaded(
        projects: _allProjectsCache,
        filteredProjects: _allProjectsCache,
        currentTab: 0,
        searchQuery: '',
        filterCategory: 'Semua',
      ));
    } catch (e) {
      emit(ClientProjectError(message: e.toString()));
    }
  }

  Future<void> _onSwitchTab(
    SwitchProjectTab event,
    Emitter<ClientProjectState> emit,
  ) async {
    final currentState = state;
    if (currentState is ClientProjectLoaded) {
      final targetProjects =
          event.tabIndex == 0 ? _allProjectsCache : _penawaranCache;

      // If cache empty, fetch
      if (targetProjects.isEmpty) {
        emit(ClientProjectLoading());
        try {
          final fetched = event.tabIndex == 0
              ? await getAllProjectsUseCase('current_user')
              : await getPenawaranUseCase('current_user');

          if (event.tabIndex == 0) {
            _allProjectsCache = fetched;
          } else {
            _penawaranCache = fetched;
          }

        emit(ClientProjectLoaded(
          projects: fetched,
          filteredProjects: fetched,
          currentTab: event.tabIndex,
          searchQuery: '',
          filterCategory: 'Semua',
        ));
      } catch (e) {
        emit(ClientProjectError(message: e.toString()));
      }
      return;
    }

    emit(currentState.copyWith(
      projects: targetProjects,
      filteredProjects: _applyFilters(targetProjects, '', 'Semua'),
      currentTab: event.tabIndex,
      searchQuery: '',
      filterCategory: 'Semua',
    ));
  }
  }

  void _onSearchProjects(
    SearchClientProjects event,
    Emitter<ClientProjectState> emit,
  ) {
    final currentState = state;
    if (currentState is ClientProjectLoaded) {
      final query = event.query.toLowerCase();
      final filtered = _applyFilters(currentState.projects, query, currentState.filterCategory);

      emit(currentState.copyWith(
        filteredProjects: filtered,
        searchQuery: query,
      ));
    }
  }

  void _onFilterProjects(
    FilterClientProjects event,
    Emitter<ClientProjectState> emit,
  ) {
    final currentState = state;
    if (currentState is ClientProjectLoaded) {
      final filtered = _applyFilters(currentState.projects, currentState.searchQuery, event.category);

      emit(currentState.copyWith(
        filteredProjects: filtered,
        filterCategory: event.category,
      ));
    }
  }

  List<ClientProjectEntity> _applyFilters(
    List<ClientProjectEntity> projects,
    String query,
    String category,
  ) {
    var filtered = projects;

    if (category == 'Design') {
      filtered = filtered.where((p) => p.professionalType == 'ARSITEK').toList();
    } else if (category == 'Pembangunan') {
      filtered = filtered.where((p) => p.professionalType == 'KONTRAKTOR').toList();
    }

    if (query.isNotEmpty) {
      filtered = filtered
          .where((p) =>
              p.name.toLowerCase().contains(query) ||
              p.location.toLowerCase().contains(query))
          .toList();
    }

    return filtered;
  }
}
