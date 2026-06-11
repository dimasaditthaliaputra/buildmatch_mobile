import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../config/injection_container.dart';
import '../bloc/client_project_bloc.dart';
import '../bloc/client_project_event.dart';
import '../bloc/client_project_state.dart';
import '../widgets/project_search_bar_widget.dart';
import '../widgets/project_tab_bar_widget.dart';
import '../widgets/project_empty_state_widget.dart';
import '../widgets/client_project_card.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../core/widgets/global_filter_bottom_sheet.dart';
import '../../../../../core/widgets/global_skeleton.dart';
import '../../../../../core/utils/screen_size.dart';

// --- Provider Wrapper ---
class ClientProjectProvider extends StatelessWidget {
  final int initialTab;
  final String? initialStatusFilter;

  const ClientProjectProvider({
    super.key,
    this.initialTab = 0,
    this.initialStatusFilter,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ClientProjectBloc>(),
      child: ClientProjectPage(
        initialTab: initialTab,
        initialStatusFilter: initialStatusFilter,
      ),
    );
  }
}

// --- Page ---
class ClientProjectPage extends StatefulWidget {
  final int initialTab;
  final String? initialStatusFilter;

  const ClientProjectPage({
    super.key,
    this.initialTab = 0,
    this.initialStatusFilter,
  });

  @override
  State<ClientProjectPage> createState() => _ClientProjectPageState();
}

class _ClientProjectPageState extends State<ClientProjectPage> {
  late int _selectedTab;
  late String? _initialStatusFilter;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _initialStatusFilter = widget.initialStatusFilter;

    final bloc = context.read<ClientProjectBloc>();
    if (_selectedTab == 0) {
      bloc.add(const LoadAllClientProjects(clientId: 'current_user'));
    } else {
      bloc.add(const LoadClientPenawaran(clientId: 'current_user'));
    }
  }

  void _onTabChanged(int index) {
    if (_selectedTab == index) return;
    setState(() => _selectedTab = index);

    final bloc = context.read<ClientProjectBloc>();
    bloc.add(SwitchProjectTab(tabIndex: index));
  }

  void _showFilterBottomSheet(BuildContext context) {
    final state = context.read<ClientProjectBloc>().state;
    String currentFilter = 'Semua';
    if (state is ClientProjectLoaded) {
      currentFilter = state.filterCategory;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return GlobalFilterBottomSheet(
          title: 'FILTER PROYEK',
          options: const ['Semua', 'Design', 'Pembangunan'],
          selectedOption: currentFilter,
          onSelected: (value) {
            context.read<ClientProjectBloc>().add(
              FilterClientProjects(category: value),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Proyek',
        backgroundColor: AppColors.surface,
        showBackButton: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                // Search bar + filter button
                ProjectSearchBarWidget(
                  onChanged: (query) {
                    context.read<ClientProjectBloc>().add(
                      SearchClientProjects(query: query),
                    );
                  },
                  onFilterTap: () => _showFilterBottomSheet(context),
                ),
                const SizedBox(height: 12),
                // Tab bar
                ProjectTabBarWidget(
                  selectedTab: _selectedTab,
                  onTabChanged: _onTabChanged,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Content area
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: () async {
                final bloc = context.read<ClientProjectBloc>();
                if (_selectedTab == 0) {
                  bloc.add(
                    const LoadAllClientProjects(clientId: 'current_user'),
                  );
                } else {
                  bloc.add(const LoadClientPenawaran(clientId: 'current_user'));
                }
                await Future.delayed(const Duration(milliseconds: 600));
              },
              child: BlocBuilder<ClientProjectBloc, ClientProjectState>(
                builder: (context, state) {
                  if (state is ClientProjectLoading) {
                    return _buildLoading();
                  }
                  if (state is ClientProjectError) {
                    return _buildError(state.message);
                  }
                  if (state is ClientProjectLoaded) {
                    return _buildProjectList(state);
                  }
                  return _buildLoading();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + context.bottomPadding),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 14.0),
          child: GlobalSkeleton.card(height: 180),
        );
      },
    );
  }

  Widget _buildError(String message) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          child: SizedBox(
            height: constraints.maxHeight,
            child: Column(
              children: [
                const Spacer(flex: 2),
                Center(
                  child: Text(
                    'Gagal memuat data. Periksa Koneksi Interne Anda',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
                const Spacer(flex: 3),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProjectList(ClientProjectLoaded state) {
    var projects = state.filteredProjects;

    // Apply initial status filter if provided from Quick Actions
    if (_initialStatusFilter != null && _initialStatusFilter!.isNotEmpty) {
      projects = projects
          .where((p) => p.status == _initialStatusFilter)
          .toList();
    }

    if (state.currentTab == 0) {
      projects = List.from(projects);
      projects.sort((a, b) {
        String statusA = a.dbStatus?.toLowerCase() ?? '';
        if (statusA.isEmpty) {
          if (a.status == 'BERJALAN') {
            statusA = 'in_progress';
          } else if (a.status == 'SELESAI') {
            statusA = 'completed';
          } else {
            statusA = 'open_bidding';
          }
        }

        String statusB = b.dbStatus?.toLowerCase() ?? '';
        if (statusB.isEmpty) {
          if (b.status == 'BERJALAN') {
            statusB = 'in_progress';
          } else if (b.status == 'SELESAI') {
            statusB = 'completed';
          } else {
            statusB = 'open_bidding';
          }
        }

        int priorityA = 99;
        if (statusA == 'in_progress') {
          priorityA = 1;
        } else if (statusA == 'open_bidding') {
          priorityA = 2;
        } else if (statusA == 'completed') {
          priorityA = 3;
        } else if (statusA == 'cancelled') {
          priorityA = 4;
        }

        int priorityB = 99;
        if (statusB == 'in_progress') {
          priorityB = 1;
        } else if (statusB == 'open_bidding') {
          priorityB = 2;
        } else if (statusB == 'completed') {
          priorityB = 3;
        } else if (statusB == 'cancelled') {
          priorityB = 4;
        }

        if (priorityA != priorityB) {
          return priorityA.compareTo(priorityB);
        }

        final createdAtA = a.createdAt ?? '';
        final createdAtB = b.createdAt ?? '';
        return createdAtB.compareTo(createdAtA);
      });
    }

    if (projects.isEmpty) {
      final isSearching = state.searchQuery.isNotEmpty;
      final isPenawaran = state.currentTab == 1;

      Widget emptyWidget;
      if (isSearching) {
        emptyWidget = const ProjectEmptyStateWidget(
          title: 'Tidak Ditemukan',
          subtitle: 'Proyek dengan kata kunci tersebut\ntidak ditemukan.',
        );
      } else {
        emptyWidget = ProjectEmptyStateWidget(
          title: isPenawaran ? 'Belum Ada Penawaran' : 'Belum Ada Proyek',
          subtitle: isPenawaran
              ? 'Penawaran yang Anda kirim akan\nmuncul di sini.'
              : 'Proyek yang Anda buat akan\nmuncul di sini.',
        );
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            child: SizedBox(
              height: constraints.maxHeight,
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  emptyWidget,
                  const Spacer(flex: 3),
                ],
              ),
            ),
          );
        },
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + context.bottomPadding),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      itemCount: projects.length,
      itemBuilder: (context, index) {
        final project = projects[index];
        return ClientProjectCard(
          project: project,
          onDetailTap: () {
            if (state.currentTab == 0) {
              // 0 = Semua Proyek
              context.push('/client-project-detail/${project.id}');
            } else {
              context.push('/penawaran-project/${project.id}');
            }
          },
        );
      },
    );
  }
}
