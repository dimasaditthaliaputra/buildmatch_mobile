import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:buildmatch_mobile/features/notifications/presentation/bloc/notification_bloc.dart';
import 'package:buildmatch_mobile/features/notifications/presentation/bloc/notification_state.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/dashboard_background_global_widget.dart';
import '../../../../../core/widgets/global_skeleton.dart';
import '../../../../../config/injection_container.dart';
import '../bloc/client_dashboard_bloc.dart';
import '../bloc/client_dashboard_event.dart';
import '../bloc/client_dashboard_state.dart';
import '../../../project/presentation/widgets/client_header_widget.dart';
import '../../../project/presentation/widgets/client_action_cards_widget.dart';
import '../../../project/presentation/widgets/ongoing_projects_section.dart';

// --- Provider Wrapper ---
class ClientDashboardProvider extends StatelessWidget {
  const ClientDashboardProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ClientDashboardBloc>(),
      child: const ClientDashboardPage(),
    );
  }
}

// --- Page ---
class ClientDashboardPage extends StatefulWidget {
  const ClientDashboardPage({super.key});

  @override
  State<ClientDashboardPage> createState() => _ClientDashboardPageState();
}

class _ClientDashboardPageState extends State<ClientDashboardPage> {
  final ScrollController _scrollController = ScrollController();
  bool _hasUnreadNotification = true;
  RealtimeChannel? _dashboardRealtimeChannel;

  @override
  void initState() {
    super.initState();
    context.read<ClientDashboardBloc>().add(
          const LoadClientDashboard(clientId: 'current_user'),
        );
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final supabase = Supabase.instance.client;
    _dashboardRealtimeChannel = supabase.channel('client_dashboard_realtime');
    
    _dashboardRealtimeChannel!.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'projects',
      callback: (payload) {
        if (mounted) {
          context.read<ClientDashboardBloc>().add(
            const RefreshClientDashboard(clientId: 'current_user'),
          );
        }
      },
    ).onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'milestones',
      callback: (payload) {
        if (mounted) {
          context.read<ClientDashboardBloc>().add(
            const RefreshClientDashboard(clientId: 'current_user'),
          );
        }
      },
    ).subscribe();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _dashboardRealtimeChannel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<ClientDashboardBloc, ClientDashboardState>(
        builder: (context, state) {
          if (state is ClientDashboardLoading) {
            return _buildLoadingState();
          }
          if (state is ClientDashboardError) {
            return _buildErrorState(state.message);
          }
          if (state is ClientDashboardLoaded) {
            return _buildLoadedState(state);
          }
          return _buildLoadingState();
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Stack(
        children: [
          const DashboardBackgroundGlobalWidget(
            heightPct: 0.3,
            minHeight: 220,
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Skeleton Header (greetings + nama)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Row(
                    children: [
                      // Avatar placeholder
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.textLight.withValues(alpha: 0.25),
                          border: Border.all(
                            color: AppColors.textLight.withValues(alpha: 0.5),
                            width: 2,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.person_rounded,
                            color: AppColors.textLight,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GlobalSkeleton.text(width: 100, height: 16),
                            const SizedBox(height: 8),
                            GlobalSkeleton.text(width: 140, height: 20),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.textLight,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Normal Actions Cards (no skeleton!)
                ClientActionCardsWidget(
                  onDesainBaru: () {},
                  onCariKontraktor: () {},
                  onListPenawaran: () {},
                  onProyekBerjalan: () {},
                ),

                const SizedBox(height: 28),

                // Ongoing Projects Skeleton Section (project berjalan)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Project Berjalan',
                        style: AppTextStyles.heading3.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                      GlobalSkeleton.text(width: 80, height: 16),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    children: [
                      GlobalSkeleton.card(height: 140),
                      const SizedBox(height: 14),
                      GlobalSkeleton.card(height: 140),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Column(
      children: [
        const DashboardBackgroundGlobalWidget(heightPct: 0.18, minHeight: 120),
        Expanded(
          child: Center(
            child: Text(
              'Terjadi kesalahan',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadedState(ClientDashboardLoaded state) {
    final dashboard = state.dashboard;

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        context.read<ClientDashboardBloc>().add(
              const RefreshClientDashboard(clientId: 'current_user'),
            );
        await Future.delayed(const Duration(milliseconds: 600));
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        child: Stack(
          children: [
            // Orange background blob
            const DashboardBackgroundGlobalWidget(
              heightPct: 0.3,
              minHeight: 220,
            ),

            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Header
                  BlocBuilder<NotificationBloc, NotificationState>(
                    builder: (context, state) {
                      final hasUnread = state is NotificationLoaded
                          ? (state.hasUnread || state.hasUnreadChat)
                          : false;
                      return ClientHeaderWidget(
                        clientName: dashboard.clientName,
                        greeting: dashboard.greeting,
                        avatarUrl: dashboard.avatarUrl,
                        hasUnreadNotification: hasUnread,
                        onNotificationTap: () {
                          context.pushNamed('notifications');
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  ClientActionCardsWidget(
                    onDesainBaru: () {
                      context.push('/design-request');
                    },
                    onCariKontraktor: () {
                      context.push('/build-request');
                    },
                    onListPenawaran: () {
                      context.push('/client-proyek?tab=1&innerTab=1');
                    },
                    onProyekBerjalan: () {
                      context.push('/client-proyek?tab=1&innerTab=0&status=BERJALAN');
                    },
                  ),

                  const SizedBox(height: 28),

                  // Ongoing Projects Section
                  OngoingProjectsSection(
                    projects: dashboard.ongoingProjects,
                    onSeeAll: () {
                      context.push('/client-proyek?tab=1&innerTab=0&status=BERJALAN');
                    },
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
