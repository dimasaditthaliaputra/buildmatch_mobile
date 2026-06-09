import 'dart:math' as math;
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
import '../bloc/contractor_dashboard_bloc.dart';
import '../widgets/dashboard_header_widget.dart';
import '../widgets/financial_summary_section.dart';
import '../widgets/active_project_section.dart';
import '../widgets/project_listing_section.dart';
import '../widgets/chart_widgets.dart';
import '../../../../core/widgets/dashboard_background_global_widget.dart';
import '../../../../core/widgets/global_skeleton.dart';

class ContractorDashboardProvider extends StatelessWidget {
  const ContractorDashboardProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ContractorDashboardBloc>(),
      child: const ContractorDashboardPage(),
    );
  }
}

class ContractorDashboardPage extends StatefulWidget {
  const ContractorDashboardPage({super.key});

  @override
  State<ContractorDashboardPage> createState() =>
      _ContractorDashboardPageState();
}

class _ContractorDashboardPageState extends State<ContractorDashboardPage> {
  final ScrollController _scrollController = ScrollController();
  final PageController _chartPageController = PageController(
    viewportFraction: 0.92,
  );
  bool _hasUnreadNotification = true;
  RealtimeChannel? _dashboardRealtimeChannel;

  @override
  void initState() {
    super.initState();
    context.read<ContractorDashboardBloc>().add(
      const LoadContractorDashboard(contractorId: 'current_user'),
    );
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final supabase = Supabase.instance.client;
    _dashboardRealtimeChannel = supabase.channel('contractor_dashboard_realtime');
    
    _dashboardRealtimeChannel!.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'projects',
      callback: (payload) {
        if (mounted) {
          context.read<ContractorDashboardBloc>().add(
            const RefreshContractorDashboard(contractorId: 'current_user'),
          );
        }
      },
    ).onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'milestones',
      callback: (payload) {
        if (mounted) {
          context.read<ContractorDashboardBloc>().add(
            const RefreshContractorDashboard(contractorId: 'current_user'),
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
      body: BlocBuilder<ContractorDashboardBloc, ContractorDashboardState>(
        builder: (context, state) {
          if (state is ContractorDashboardLoading) {
            return _buildLoadingState();
          }
          if (state is ContractorDashboardError) {
            return _buildErrorState(state.message);
          }
          if (state is ContractorDashboardLoaded) {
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
          const DashboardBackgroundGlobalWidget(),
          SafeArea(
            child: GlobalSkeleton(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 8.0,
                      left: 16,
                      right: 16,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 140,
                              height: 16,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: 80,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: 120,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: 120,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: List.generate(
                        3,
                        (index) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Column(
      children: [
        _buildOrangeHeader(),
        Expanded(
          child: Center(
            child: Text(
              'Error: $message',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrangeHeader() {
    return Container(
      height: math.max(
        context.heightPct(0.15) + MediaQuery.of(context).padding.top,
        100.0,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryMedium, AppColors.primaryDark],
        ),
      ),
    );
  }

  Widget _buildLoadedState(ContractorDashboardLoaded state) {
    final dashboard = state.dashboard;

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        context.read<ContractorDashboardBloc>().add(
          const RefreshContractorDashboard(contractorId: 'current_user'),
        );
        await Future.delayed(const Duration(milliseconds: 600));
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: Stack(
          children: [
            const DashboardBackgroundGlobalWidget(),

            SafeArea(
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
                          contractorName: dashboard.contractorName,
                          contractorRole: dashboard.contractorRole,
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

                  const SizedBox(height: 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ProjectListingSection(
                      listings: dashboard.projectListings,
                      onSeeAll: () async {
                        await context.push('/contractor-proyek-requests');
                        if (context.mounted) {
                          context.read<ContractorDashboardBloc>().add(
                            const RefreshContractorDashboard(contractorId: 'current_user'),
                          );
                        }
                      },
                      onDetailTap: (listing) async {
                        await context.push('/proyek-detail/${listing.id}');
                        if (context.mounted) {
                          context.read<ContractorDashboardBloc>().add(
                            const RefreshContractorDashboard(contractorId: 'current_user'),
                          );
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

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
                    padding: EdgeInsets.symmetric(
                      horizontal: context.widthPct(0.04),
                    ),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
