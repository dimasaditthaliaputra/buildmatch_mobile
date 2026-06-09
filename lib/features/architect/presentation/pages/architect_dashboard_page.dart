import 'dart:math' as math;
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_dashboard_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:buildmatch_mobile/features/notifications/presentation/bloc/notification_bloc.dart';
import 'package:buildmatch_mobile/features/notifications/presentation/bloc/notification_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../config/injection_container.dart';
import '../widgets/dashboard/dashboard_header_widget.dart';
import '../widgets/dashboard/financial_summary_section.dart';
import '../widgets/dashboard/active_project_section.dart';
import '../widgets/dashboard/project_listing_section.dart';
import '../widgets/dashboard/chart_widgets.dart';
import '../../../../core/widgets/dashboard_background_global_widget.dart';
import '../../../../core/widgets/global_skeleton.dart';

class ArchitectDashboardProvider extends StatelessWidget {
  const ArchitectDashboardProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ArchitectDashboardBloc>(),
      child: const ArchitectDashboardPage(),
    );
  }
}

class ArchitectDashboardPage extends StatefulWidget {
  const ArchitectDashboardPage({super.key});

  @override
  State<ArchitectDashboardPage> createState() =>
      _ArchitectDashboardPageState();
}

class _ArchitectDashboardPageState extends State<ArchitectDashboardPage> {
  final ScrollController _scrollController = ScrollController();
  final PageController _chartPageController = PageController(viewportFraction: 0.92);
  bool _hasUnreadNotification = true;
  RealtimeChannel? _dashboardRealtimeChannel;

  @override
  void initState() {
    super.initState();
    context.read<ArchitectDashboardBloc>().add(
      const LoadArchitectDashboard(architectId: 'current_user'),
    );
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final supabase = Supabase.instance.client;
    _dashboardRealtimeChannel = supabase.channel('architect_dashboard_realtime');
    
    _dashboardRealtimeChannel!.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'projects',
      callback: (payload) {
        if (mounted) {
          context.read<ArchitectDashboardBloc>().add(
            const RefreshArchitectDashboard(architectId: 'current_user'),
          );
        }
      },
    ).onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'milestones',
      callback: (payload) {
        if (mounted) {
          context.read<ArchitectDashboardBloc>().add(
            const RefreshArchitectDashboard(architectId: 'current_user'),
          );
        }
      },
    ).subscribe();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _chartPageController.dispose();
    _dashboardRealtimeChannel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeData().scaffoldBackgroundColor,
      body: BlocBuilder<ArchitectDashboardBloc, ArchitectDashboardState>(
        builder: (context, state) {
          if (state is ArchitectDashboardLoading) {
            return _buildSkeletonState(context); // Menggunakan Skeleton saat loading
          }
          if (state is ArchitectDashboardError) {
            return _buildErrorState(state.message);
          }
          if (state is ArchitectDashboardLoaded) {
            return _buildLoadedState(state);
          }
          return _buildSkeletonState(context); // Fallback ke Skeleton
        },
      ),
    );
  }

  Widget _buildSkeletonState(BuildContext context) {
    return Stack(
      children: [
        const DashboardBackgroundGlobalWidget(),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(), // Matikan scroll saat loading
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                  child: Row(
                    children: [
                      GlobalSkeleton.avatar(size: 56),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GlobalSkeleton.text(width: 140, height: 20, borderRadius: 6),
                          const SizedBox(height: 8),
                          GlobalSkeleton.text(width: 100, height: 14, borderRadius: 4),
                        ],
                      ),
                      const Spacer(),
                      GlobalSkeleton.avatar(size: 44), // Icon Notifikasi
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlobalSkeleton.card(height: 120, borderRadius: 16),
                ),

                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlobalSkeleton.text(width: 120, height: 20),
                      GlobalSkeleton.text(width: 60, height: 14),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: List.generate(2, (index) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GlobalSkeleton.card(width: 280, height: 160, borderRadius: 16),
                    )),
                  ),
                ),

                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlobalSkeleton.text(width: 120, height: 20),
                      GlobalSkeleton.text(width: 60, height: 14),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: List.generate(2, (index) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GlobalSkeleton.card(width: 280, height: 180, borderRadius: 16),
                    )),
                  ),
                ),

                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlobalSkeleton.text(width: 100, height: 24),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlobalSkeleton.card(width: double.infinity, height: 220, borderRadius: 16),
                ),
                
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(String message) {
    return Column(
      children: [
        _buildOrangeHeader(),
        Expanded(
          child: Center(
            child: Text('Error: $message', style: const TextStyle(color: AppColors.primary)),
          ),
        ),
      ],
    );
  }

  Widget _buildOrangeHeader() {
    return Container(
      height: math.max(
          context.heightPct(0.15) + MediaQuery.of(context).padding.top, 100.0),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryMedium, AppColors.primaryDark],
        ),
      ),
    );
  }

  Widget _buildLoadedState(ArchitectDashboardLoaded state) {
    final dashboard = state.dashboard;

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        context.read<ArchitectDashboardBloc>().add(
          const RefreshArchitectDashboard(architectId: 'current_user'),
        );
        await Future.delayed(const Duration(milliseconds: 600));
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        child: Stack(
          children: [
            const DashboardBackgroundGlobalWidget(),

            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: BlocBuilder<NotificationBloc, NotificationState>(
                      builder: (context, state) {
                        final hasUnread = state is NotificationLoaded
                            ? (state.hasUnread || state.hasUnreadChat)
                            : false;
                        return DashboardHeaderWidget(
                          architectName: dashboard.architectName,
                          architectRole: dashboard.architecRole,
                          avatarUrl: dashboard.avatarUrl,
                          hasUnreadNotification: hasUnread,
                          onNotificationTap: () {
                            context.pushNamed('notifications');
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  FinancialSummarySection(summary: dashboard.financialSummary),

                  const SizedBox(height: 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ActiveProjectSection(
                      projects: dashboard.activeProjects,
                      onSeeAll: () {},
                    ),
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ProjectListingSection(
                      listings: dashboard.projectListings,
                      onSeeAll: () {
                        context.push('/architect-proyek-requests');
                      },
                        onDetailTap: (listing) async {
                          await context.push(
                            '/architect-project-detail/${listing.id}',
                            extra: true,
                          );
                          if (context.mounted) {
                            context.read<ArchitectDashboardBloc>().add(
                              const RefreshArchitectDashboard(architectId: 'current_user'),
                            );
                          }
                        },
                   ),
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Grafik',
                      style: AppTextStyles.heading3.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.04)),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: context.widthPct(0.92),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FinancialChartWidget(
                                data: dashboard.financialChartData,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: context.widthPct(0.92),
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ProjectDonutChart(
                                stats: dashboard.projectStats,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 2),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}