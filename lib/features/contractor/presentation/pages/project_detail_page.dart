import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/file_helper.dart' as file_helper;
import '../../../../core/utils/attachment_cache_manager.dart';

import '../../../../core/utils/snackbar_utils.dart';

import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/widgets/main_button.dart';
import '../../../../core/widgets/file_row.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/widgets/cached_avatar.dart';
import '../../domain/entities/contractor_project_detail_entity.dart';
import '../../domain/entities/contractor_project_list_entity.dart';
import '../../domain/entities/contractor_project_request_entity.dart';
import '../bloc/contractor_project_detail_bloc.dart';
import '../bloc/contractor_project_detail_event.dart';
import '../bloc/contractor_project_detail_state.dart';

import '../widgets/detail_row.dart';
import '../widgets/insight_item.dart';

class ProjectDetailPage extends StatelessWidget {
  final String projectId;
  final bool isFromRequest;

  const ProjectDetailPage({
    super.key,
    required this.projectId,
    this.isFromRequest = true,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ContractorProjectDetailBloc>(),
      child: _ProjectDetailView(
        projectId: projectId,
        isFromRequest: isFromRequest,
      ),
    );
  }
}

class _ProjectDetailView extends StatefulWidget {
  final String projectId;
  final bool isFromRequest;

  const _ProjectDetailView({
    required this.projectId,
    required this.isFromRequest,
  });

  @override
  State<_ProjectDetailView> createState() => _ProjectDetailViewState();
}

class _ProjectDetailViewState extends State<_ProjectDetailView> {
  RealtimeChannel? _projectSubscription;

  @override
  void initState() {
    super.initState();
    context.read<ContractorProjectDetailBloc>().add(
      LoadContractorProjectDetail(widget.projectId),
    );
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final supabase = Supabase.instance.client;
    _projectSubscription = supabase
        .channel('public:projects:id=${widget.projectId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'projects',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: widget.projectId,
          ),
          callback: (payload) {
            debugPrint('Realtime contractor project update received: ${payload.toString()}');
            if (mounted) {
              context.read<ContractorProjectDetailBloc>().add(
                LoadContractorProjectDetail(widget.projectId),
              );
            }
          },
        );
    _projectSubscription?.subscribe();
  }

  @override
  void dispose() {
    if (_projectSubscription != null) {
      Supabase.instance.client.removeChannel(_projectSubscription!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<
      ContractorProjectDetailBloc,
      ContractorProjectDetailState
    >(
      builder: (context, state) {
        if (state.isLoading) {
          return const _ProjectDetailSkeleton();
        }

        if (state.project == null) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: Text('Proyek tidak ditemukan')),
          );
        }

        return _ProjectDetailContent(
          project: state.project!,
          isFromRequest: widget.isFromRequest,
        );
      },
    );
  }
}

class _ProjectDetailSkeleton extends StatelessWidget {
  const _ProjectDetailSkeleton();

  @override
  Widget build(BuildContext context) {
    final double heroHeight = context.heightPct(0.30).clamp(200.0, 320.0);
    final double bottomButtonHeight = context
        .heightPct(0.11)
        .clamp(80.0, 110.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(overscroll: false),
            child: CustomScrollView(
              physics: const ClampingScrollPhysics(),
              slivers: [
                _buildHeroAppBar(context, heroHeight),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      SizedBox(height: context.heightPct(0.02)),
                      _buildStatsRow(context),
                      SizedBox(height: context.heightPct(0.02)),
                      _buildKonstruksiCard(context),
                      SizedBox(height: context.heightPct(0.02)),
                      _buildBudgetCard(context),
                      SizedBox(height: context.heightPct(0.02)),
                      _buildDeskripsiCard(context),
                      SizedBox(height: context.heightPct(0.02)),
                      _buildFileDesainCard(context),
                      SizedBox(height: context.heightPct(0.02)),
                      _buildInsightPenawaranCard(context),
                      SizedBox(height: context.heightPct(0.02)),
                      _buildClientCard(context),
                      SizedBox(height: bottomButtonHeight),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _buildBottomButton(context),
        ],
      ),
    );
  }

  Widget _buildHeroAppBar(BuildContext context, double heroHeight) {
    final double backBtnSize = context.widthPct(0.10).clamp(36.0, 48.0);

    return SliverAppBar(
      expandedHeight: heroHeight,
      stretch: false,
      pinned: true,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      leading: Padding(
        padding: EdgeInsets.only(
          left: context.widthPct(0.03),
          top: 4,
          bottom: 4,
        ),
        child: Container(
          width: backBtnSize,
          height: backBtnSize,
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.8),
            shape: BoxShape.circle,
          ),
          child: Icon(
            LucideIcons.arrowLeft,
            color: AppColors.textPrimary,
            size: backBtnSize * 0.5,
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            const GlobalSkeleton(
              width: double.infinity,
              height: double.infinity,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.shadowDark.withValues(alpha: 0.87),
                  ],
                  stops: const [0.5, 1.0],
                ),
              ),
            ),
            Positioned(
              left: context.widthPct(0.04),
              right: context.widthPct(0.04),
              bottom: context.heightPct(0.02),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlobalSkeleton.text(
                    width: context.widthPct(0.6),
                    height: context.widthPct(0.055).clamp(18.0, 24.0),
                  ),
                  SizedBox(height: context.heightPct(0.01)),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.mapPin,
                        size: context.widthPct(0.04).clamp(14.0, 18.0),
                        color: AppColors.textLight.withValues(alpha: 0.6),
                      ),
                      SizedBox(width: context.widthPct(0.01)),
                      GlobalSkeleton.text(
                        width: context.widthPct(0.3),
                        height: context.widthPct(0.035).clamp(12.0, 14.0),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.04)),
      child: Row(
        children: List.generate(
          4,
          (index) => Expanded(
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.01)),
              padding: EdgeInsets.symmetric(
                vertical: context.heightPct(0.015).clamp(10.0, 16.0),
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryUltraLightGrey,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlobalSkeleton.text(
                    width: context.widthPct(0.12),
                    height: context.widthPct(0.035).clamp(12.0, 16.0),
                  ),
                  SizedBox(height: context.heightPct(0.006)),
                  GlobalSkeleton.text(
                    width: context.widthPct(0.08),
                    height: context.widthPct(0.028).clamp(10.0, 12.0),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKonstruksiCard(BuildContext context) {
    final double titleFontSize = context.widthPct(0.045).clamp(16.0, 20.0);

    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlobalSkeleton.text(
            width: context.widthPct(0.4),
            height: titleFontSize,
          ),
          SizedBox(height: context.heightPct(0.016)),
          ...List.generate(
            5,
            (index) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GlobalSkeleton.text(
                    width: context.widthPct(0.25),
                    height: 14,
                  ),
                  GlobalSkeleton.text(
                    width: context.widthPct(0.35),
                    height: 14,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetCard(BuildContext context) {
    final double titleFontSize = context.widthPct(0.045).clamp(16.0, 20.0);

    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlobalSkeleton.text(
            width: context.widthPct(0.5),
            height: titleFontSize,
          ),
          SizedBox(height: context.heightPct(0.016)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.widthPct(0.04)),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: const Border(
                left: BorderSide(color: AppColors.primaryGrey, width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlobalSkeleton.text(width: context.widthPct(0.4), height: 12),
                SizedBox(height: context.heightPct(0.008)),
                GlobalSkeleton.text(width: context.widthPct(0.6), height: 18),
                SizedBox(height: context.heightPct(0.006)),
                GlobalSkeleton.text(width: context.widthPct(0.3), height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeskripsiCard(BuildContext context) {
    final double titleFontSize = context.widthPct(0.045).clamp(16.0, 20.0);

    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlobalSkeleton.text(
            width: context.widthPct(0.45),
            height: titleFontSize,
          ),
          SizedBox(height: context.heightPct(0.016)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.widthPct(0.04)),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: const Border(
                left: BorderSide(color: AppColors.primaryGrey, width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlobalSkeleton.text(width: double.infinity, height: 14),
                SizedBox(height: 6),
                GlobalSkeleton.text(width: double.infinity, height: 14),
                SizedBox(height: 6),
                GlobalSkeleton.text(width: context.widthPct(0.5), height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileDesainCard(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GlobalSkeleton.text(
                width: context.widthPct(0.4),
                height: context.widthPct(0.045).clamp(16.0, 20.0),
              ),
              GlobalSkeleton.text(width: 80, height: 14),
            ],
          ),
          SizedBox(height: context.heightPct(0.015)),
          ...List.generate(
            2,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryUltraLightGrey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        LucideIcons.fileText,
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GlobalSkeleton.text(width: 140, height: 14),
                          const SizedBox(height: 4),
                          GlobalSkeleton.text(width: 60, height: 10),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.download,
                      color: AppColors.textSecondary.withValues(alpha: 0.5),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightPenawaranCard(BuildContext context) {
    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GlobalSkeleton.text(
                width: context.widthPct(0.42),
                height: context.widthPct(0.045).clamp(16.0, 20.0),
              ),
              Container(
                width: 48,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.primaryLightGrey,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPct(0.02)),
          Row(
            children: List.generate(
              3,
              (index) => Expanded(
                child: Container(
                  margin: EdgeInsets.only(
                    left: index == 0 ? 0 : 4,
                    right: index == 2 ? 0 : 4,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      GlobalSkeleton.text(width: 40, height: 18),
                      const SizedBox(height: 6),
                      GlobalSkeleton.text(width: 60, height: 10),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientCard(BuildContext context) {
    final double avatarSize = context.widthPct(0.14).clamp(48.0, 64.0);

    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Row(
        children: [
          GlobalSkeleton.avatar(size: avatarSize),
          SizedBox(width: context.widthPct(0.04)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlobalSkeleton.text(width: 120, height: 16),
                SizedBox(height: context.heightPct(0.008)),
                GlobalSkeleton.text(width: 160, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowDark.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.widthPct(0.04),
              vertical: context.heightPct(0.015),
            ),
            child: GlobalSkeleton(
              borderRadius: 24,
              child: Container(
                width: double.infinity,
                height: context.heightPct(0.06).clamp(48.0, 56.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectDetailContent extends StatelessWidget {
  final ContractorProjectDetailEntity project;
  final bool isFromRequest;

  const _ProjectDetailContent({
    required this.project,
    required this.isFromRequest,
  });

  @override
  Widget build(BuildContext context) {
    final double heroHeight = context.heightPct(0.30).clamp(200.0, 320.0);
    final double bottomButtonHeight = context
        .heightPct(0.11)
        .clamp(80.0, 110.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async {
              context.read<ContractorProjectDetailBloc>().add(
                    LoadContractorProjectDetail(project.id),
                  );
              await Future.delayed(const Duration(milliseconds: 800));
            },
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(overscroll: false),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _buildHeroAppBar(context, heroHeight),
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        SizedBox(height: context.heightPct(0.02)),
                        _buildStatsRow(context),
                        SizedBox(height: context.heightPct(0.02)),
                        _buildKonstruksiCard(context),
                        SizedBox(height: context.heightPct(0.02)),
                        _buildBudgetCard(context),
                        SizedBox(height: context.heightPct(0.02)),
                        _buildDeskripsiCard(context),
                        SizedBox(height: context.heightPct(0.02)),
                        _buildFileDesainCard(context),
                        SizedBox(height: context.heightPct(0.02)),
                        _buildInsightPenawaranCard(context),
                        SizedBox(height: context.heightPct(0.02)),
                        _buildClientCard(context),
                        SizedBox(
                          height: bottomButtonHeight + context.heightPct(0.05),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildBottomButton(context),
        ],
      ),
    );
  }

  Widget _buildHeroAppBar(BuildContext context, double heroHeight) {
    final double backBtnSize = context.widthPct(0.10).clamp(36.0, 48.0);
    final double titleFontSize = context.widthPct(0.055).clamp(18.0, 24.0);
    final double subFontSize = context.widthPct(0.035).clamp(12.0, 14.0);

    return SliverAppBar(
      expandedHeight: heroHeight,
      stretch: false,
      pinned: true,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      leading: Padding(
        padding: EdgeInsets.only(
          left: context.widthPct(0.03),
          top: 4,
          bottom: 4,
        ),
        child: GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            width: backBtnSize,
            height: backBtnSize,
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons.arrowLeft,
              color: AppColors.textPrimary,
              size: backBtnSize * 0.5,
            ),
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            project.thumbnailUrl.startsWith('http://') ||
                    project.thumbnailUrl.startsWith('https://')
                ? Image.network(
                    project.thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.surfaceCream,
                      child: Icon(
                        LucideIcons.building2,
                        size: context.widthPct(0.16),
                        color: AppColors.primaryLight,
                      ),
                    ),
                  )
                : Image.asset(
                    project.thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.surfaceCream,
                      child: Icon(
                        LucideIcons.building2,
                        size: context.widthPct(0.16),
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.shadowDark.withValues(alpha: 0.87),
                  ],
                  stops: const [0.5, 1.0],
                ),
              ),
            ),
            Positioned(
              left: context.widthPct(0.04),
              right: context.widthPct(0.04),
              bottom: context.heightPct(0.02),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    project.title,
                    style: GoogleFonts.inter(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textLight,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: context.heightPct(0.01)),
                  InkWell(
                    onTap: () async {
                      Uri uri;
                      final lat = project.latitude;
                      final lng = project.longitude;
                      if (lat != null && lng != null) {
                        uri = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
                        );
                      } else {
                        final searchQuery = project.location.isNotEmpty ? project.location : project.city;
                        uri = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(searchQuery)}',
                        );
                      }
                      try {
                        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
                        if (!launched && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Tidak dapat membuka aplikasi peta.')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Gagal membuka peta: $e')),
                          );
                        }
                      }
                    },
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2.0),
                            child: Icon(
                              LucideIcons.navigation,
                              size: context.widthPct(0.04).clamp(14.0, 18.0),
                              color: AppColors.textLight,
                            ),
                          ),
                          SizedBox(width: context.widthPct(0.02)),
                          Expanded(
                            child: Text(
                              project.location,
                              style: GoogleFonts.inter(
                                fontSize: subFontSize,
                                color: AppColors.textLight,
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                              ),
                            ),
                          ),
                          SizedBox(width: context.widthPct(0.01)),
                          Icon(
                            LucideIcons.chevronRight,
                            size: context.widthPct(0.045).clamp(16.0, 20.0),
                            color: AppColors.textLight,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    String tinggiStr = project.buildingHeight;
    if (tinggiStr.contains('(') && tinggiStr.contains(')')) {
      tinggiStr = tinggiStr.split('(').last.replaceAll(')', '').trim();
    }

    final stats = [
      (value: project.buildingAreaM2, label: 'Luas', isHighlight: true),
      (value: tinggiStr, label: 'Tinggi', isHighlight: false),
      (value: project.startDate, label: 'Mulai', isHighlight: true),
      (value: project.endDate, label: 'Selesai', isHighlight: false),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.04)),
      child: Row(
        children: stats
            .map(
              (s) => Expanded(
                child: _buildStatChip(
                  context,
                  value: s.value,
                  label: s.label,
                  isHighlight: s.isHighlight,
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildStatChip(
    BuildContext context, {
    required String value,
    required String label,
    required bool isHighlight,
  }) {
    final double valueFontSize = context.widthPct(0.035).clamp(12.0, 16.0);
    final double labelFontSize = context.widthPct(0.028).clamp(10.0, 12.0);
    final double chipPadV = context.heightPct(0.015).clamp(10.0, 16.0);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.01)),
      padding: EdgeInsets.symmetric(vertical: chipPadV),
      decoration: BoxDecoration(
        color: isHighlight ? AppColors.textOrangeDark : AppColors.surfaceCream,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: valueFontSize,
              fontWeight: FontWeight.w700,
              color: isHighlight
                  ? AppColors.textLight
                  : AppColors.textOrangeDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: context.heightPct(0.003)),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: labelFontSize,
              fontWeight: FontWeight.w500,
              color: isHighlight
                  ? AppColors.textLight.withValues(alpha: 0.9)
                  : AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKonstruksiCard(BuildContext context) {
    final String shortTitle = project.title.split(' – ').first;
    final double titleFontSize = context.widthPct(0.045).clamp(16.0, 20.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlobalCard(
          margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
          width: double.infinity,
          backgroundColor: AppColors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Detail Konstruksi',
                style: AppTextStyles.heading3.copyWith(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: context.heightPct(0.016)),
              DetailRow(label: 'Judul Projek', value: shortTitle),
              DetailRow(label: 'Luas Bangunan', value: project.buildingAreaM2),
              DetailRow(label: 'Tinggi Bangunan', value: project.buildingHeight),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetCard(BuildContext context) {
    final double titleFontSize = context.widthPct(0.045).clamp(16.0, 20.0);
    final double budgetFontSize = context.widthPct(0.045).clamp(16.0, 20.0);
    final double labelFontSize = context.widthPct(0.030).clamp(11.0, 14.0);

    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Budget Pembangunan',
            style: AppTextStyles.heading3.copyWith(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: context.heightPct(0.016)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.widthPct(0.04)),
            decoration: BoxDecoration(
              color: AppColors.surfacePale,
              borderRadius: BorderRadius.circular(10),
              border: const Border(
                left: BorderSide(color: AppColors.textOrangeDark, width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estimasi Total Budget',
                  style: GoogleFonts.inter(
                    fontSize: labelFontSize,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                ),
                SizedBox(height: context.heightPct(0.005)),
                Text(
                  '${project.budgetMin} - ${project.budgetMax}',
                  style: GoogleFonts.inter(
                    fontSize: budgetFontSize,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textOrangeDark,
                  ),
                ),
                SizedBox(height: context.heightPct(0.003)),
                Text(
                  'IDR · Negosiasi terbuka',
                  style: GoogleFonts.inter(
                    fontSize: labelFontSize - 1,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textOrangeDark.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeskripsiCard(BuildContext context) {
    final double titleFontSize = context.widthPct(0.045).clamp(16.0, 20.0);
    final double descFontSize = context.widthPct(0.035).clamp(12.0, 15.0);

    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Deskripsi Tambahan',
            style: AppTextStyles.heading3.copyWith(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: context.heightPct(0.016)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.widthPct(0.04)),
            decoration: BoxDecoration(
              color: AppColors.surfacePale,
              borderRadius: BorderRadius.circular(10),
              border: const Border(
                left: BorderSide(color: AppColors.textOrangeDark, width: 4),
              ),
            ),
            child: Text(
              project.description,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textDark,
                height: 1.6,
                fontWeight: FontWeight.w500,
                fontSize: descFontSize,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _getStoragePath(String url) {
    final keyword = 'storage_public/';
    final index = url.indexOf(keyword);
    if (index != -1) {
      return url.substring(index + keyword.length);
    }
    return null;
  }

  Future<Uint8List> _downloadBytes(String url, String type) async {
    final cached = await AttachmentCacheManager.getCachedFile(url, type);
    if (cached != null) {
      return await cached.readAsBytes();
    }

    Uint8List bytes;
    final path = _getStoragePath(url);
    if (path != null) {
      try {
        final fetched = await Supabase.instance.client.storage
            .from('storage_public')
            .download(path);
        bytes = fetched;
      } catch (_) {
        final response = await http.get(Uri.parse(url));
        if (response.statusCode != 200) {
          throw Exception('Gagal mengunduh data berkas');
        }
        bytes = response.bodyBytes;
      }
    } else {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Gagal mengunduh data berkas');
      }
      bytes = response.bodyBytes;
    }

    AttachmentCacheManager.saveToCache(url, type, bytes).catchError((e) {
      debugPrint('Background caching failed: $e');
      return File('');
    });

    return bytes;
  }

  void _showLoadingDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadFile(BuildContext context, String url, String fileName, String fileType) async {
    if (url.isEmpty) {
      SnackbarUtils.showError('File tidak memiliki URL unduhan yang valid.');
      return;
    }

    _showLoadingDialog(context, 'Mengunduh file...');

    try {
      final bytes = await _downloadBytes(url, fileType.toLowerCase());
      
      final uri = Uri.parse(url);
      final filename = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : fileName;

      await file_helper.downloadBlob(bytes, filename);
      
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }
      
      if (kIsWeb) {
        SnackbarUtils.showSuccess('File berhasil diunduh ke folder Downloads.');
      } else {
        SnackbarUtils.showSuccess('File berhasil disimpan!');
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }
      debugPrint('Gagal mengunduh file: $e');
      SnackbarUtils.showError('Gagal mengunduh file');
    }
  }

  Widget _buildFileDesainCard(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'File Pendukung',
                style: AppTextStyles.heading3.copyWith(
                  fontSize: context.widthPct(0.045).clamp(16.0, 20.0),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              GestureDetector(
                onTap: () {
                  if (project.files.isEmpty) {
                    SnackbarUtils.showError('Tidak ada file untuk diunduh.');
                    return;
                  }
                  for (final file in project.files) {
                    _downloadFile(context, file.url, file.name, file.type);
                  }
                },
                child: Text(
                  'Unduh Semua',
                  style: GoogleFonts.inter(
                    fontSize: context.widthPct(0.033).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPct(0.015)),
          ...project.files.map(
            (file) => FileRow(
              fileName: file.name,
              fileType: file.type,
              fileSize: file.size,
              onDownload: () => _downloadFile(context, file.url, file.name, file.type),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightPenawaranCard(BuildContext context) {
    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surfacePale,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Insight Penawaran',
                style: AppTextStyles.heading3.copyWith(
                  fontSize: context.widthPct(0.045).clamp(16.0, 20.0),
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Live',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textLight,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPct(0.02)),
          Row(
            children: [
              InsightItem(
                value: project.bidCount.toString(),
                label: 'Bid Masuk',
              ),
              SizedBox(width: context.widthPct(0.02)),
              InsightItem(value: project.avgBid, label: 'Rata Bid'),
              SizedBox(width: context.widthPct(0.02)),
              InsightItem(value: project.avgWorkDays, label: 'Rata Pekerjaan'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClientCard(BuildContext context) {
    final client = project.client;
    final double avatarSize = context.widthPct(0.14).clamp(48.0, 64.0);
    final double nameFontSize = context.widthPct(0.040).clamp(14.0, 18.0);
    final double subFontSize = context.widthPct(0.030).clamp(11.0, 13.0);

    return GlobalCard(
      margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      width: double.infinity,
      backgroundColor: AppColors.surface,
      child: Row(
        children: [
          CachedAvatar(
            imageUrl: client.avatarUrl,
            size: avatarSize,
            borderWidth: 0,
            backgroundColor: AppColors.textOrangeDark,
            iconColor: Colors.white,
          ),
          SizedBox(width: context.widthPct(0.04)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  client.name,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: nameFontSize,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: context.heightPct(0.005)),
                Text(
                  '${client.isVerified ? 'Klien Terverifikasi ✓' : 'Klien'} · ${client.location}',
                  style: GoogleFonts.inter(
                    fontSize: subFontSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(BuildContext context) {
    final bool effectiveIsFromRequest =
        project.status == ProjectRequestStatus.offering;
    final double btnVertPad = context.heightPct(0.02).clamp(14.0, 20.0);
    final double btnFontSize = context.widthPct(0.045).clamp(16.0, 18.0);

    final String buttonText = effectiveIsFromRequest
        ? (project.hasSubmittedBid
              ? 'Penawaran Sudah Dikirim'
              : 'Kirim Penawaran')
        : 'Lihat Milestone';

    final VoidCallback? onPressed =
        (effectiveIsFromRequest && project.hasSubmittedBid)
        ? null
        : () {
            if (effectiveIsFromRequest) {
              context.pushNamed('contractor-proyek-offer', extra: project);
            } else {
              final projectListEntity = ContractorProjectListEntity(
                id: project.id,
                name: project.title,
                location: project.location,
                startDate:
                    DateTime.tryParse(project.startDate) ?? DateTime.now(),
                clientName: project.client.name,
                clientId: project.client.id,
                totalNilaiKontrak: project.totalNilaiKontrak,
                status: project.status == ProjectRequestStatus.completed
                    ? ProjectStatus.selesai
                    : ProjectStatus.berjalan,
              );
              context.pushNamed(
                'milestone-contractor', 
                extra: projectListEntity,
              );
            }
          };

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowDark.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.widthPct(0.04),
              vertical: context.heightPct(0.015),
            ),
            child: SizedBox(
              width: double.infinity,
              child: MainButton(
                text: buttonText,
                borderRadius: 24,
                fontSize: btnFontSize,
                padding: EdgeInsets.symmetric(vertical: btnVertPad),
                onPressed: onPressed,
                backgroundColor:
                    (effectiveIsFromRequest && project.hasSubmittedBid)
                    ? AppColors.primary.withOpacity(0.4)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
