import 'package:buildmatch_mobile/features/architect/domain/entities/architect_project_detail_entity.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_detail_bloc.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_detail_event.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_detail_state.dart';
import 'package:buildmatch_mobile/features/inbox/presentation/widgets/full_screen_attachment_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


import '../../../../../config/injection_container.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/main_button.dart';
import '../../../../../core/widgets/file_row.dart';
import '../../../../../core/widgets/global_card.dart';
import '../../../../../core/widgets/global_skeleton.dart';

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../../core/utils/attachment_cache_manager.dart';
import '../../../../../core/utils/file_helper.dart' as file_helper;
import '../../../../../core/utils/snackbar_utils.dart';


// --- Private Components Replicating Architect's Design ---

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final double fontSize = context.widthPct(0.035).clamp(12.0, 14.0);
    final double dotSize = context.widthPct(0.025).clamp(8.0, 12.0);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.heightPct(0.010)),
      child: Row(
        children: [
          Container(
            width: dotSize,
            height: dotSize,
            margin: EdgeInsets.only(right: context.widthPct(0.03)),
            decoration: const BoxDecoration(
              color: AppColors.surfaceCream,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: AppColors.textMid,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightItem extends StatelessWidget {
  final String value;
  final String label;

  const _InsightItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final double valueFontSize = context.widthPct(0.040).clamp(14.0, 18.0);
    final double labelFontSize = context.widthPct(0.025).clamp(9.0, 11.0);

    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: context.heightPct(0.015),
          horizontal: context.widthPct(0.01),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: valueFontSize,
                fontWeight: FontWeight.w700,
                color: AppColors.textOrangeDark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: context.heightPct(0.005)),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: labelFontSize,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// --- Page Implementation ---

class ArchitectProjectDetailPage extends StatelessWidget {
  final String projectId;
   final bool isFromRequest;

  const ArchitectProjectDetailPage({super.key, required this.projectId, this.isFromRequest = false});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<ArchitectProjectDetailBloc>()
            ..add(LoadArchitectProjectDetail(projectId)),
      child: _ArchitectProjectDetailPage(projectId: projectId, isFromRequest: isFromRequest),
    );
  }
}

class _ArchitectProjectDetailPage extends StatefulWidget {
  final String projectId;
  final bool isFromRequest;

  const _ArchitectProjectDetailPage({
    required this.projectId,
    required this.isFromRequest,
  });

  @override
  State<_ArchitectProjectDetailPage> createState() => _ArchitectProjectDetailPageState();
}

class _ArchitectProjectDetailPageState extends State<_ArchitectProjectDetailPage> {
  RealtimeChannel? _projectSubscription;

  @override
  void initState() {
    super.initState();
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
            debugPrint('Realtime architect project update received: ${payload.toString()}');
            if (mounted) {
              context.read<ArchitectProjectDetailBloc>().add(
                LoadArchitectProjectDetail(widget.projectId),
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
    return BlocBuilder<ArchitectProjectDetailBloc, ArchitectProjectDetailState>(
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

        return _ArchitectProjectDetailContent(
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
                      _buildMitraCard(context),
                      SizedBox(
                        height: bottomButtonHeight + context.heightPct(0.05),
                      ),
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

  Widget _buildMitraCard(BuildContext context) {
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
        padding: EdgeInsets.fromLTRB(
          context.widthPct(0.04),
          context.heightPct(0.015),
          context.widthPct(0.04),
          context.heightPct(0.034),
        ),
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
    );
  }
}

class _ProjectDetailContent extends StatelessWidget {
  final ArchitectProjectDetailEntity project;

  const _ProjectDetailContent({required this.project});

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
                      _buildMitraCard(context),
                      SizedBox(
                        height: bottomButtonHeight + context.heightPct(0.05),
                      ),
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
            project.imageUrl.startsWith('http')
                ? Image.network(
                    project.imageUrl,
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
                    project.imageUrl,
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
                      final lat = project.projectLatitude;
                      final lng = project.projectLongitude;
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
      (value: project.buildingArea, label: 'Luas', isHighlight: true),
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
              DetailRow(label: 'Judul Proyek', value: shortTitle),
              DetailRow(label: 'Luas Bangunan', value: project.buildingArea),
              DetailRow(label: 'Tinggi Bangunan', value: project.buildingHeight),
              DetailRow(label: 'Target Mulai', value: project.startDate),
            ],
          ),
          SizedBox(height: context.heightPct(0.016)),
          _DetailRow(label: 'Judul Projek', value: shortTitle),
          _DetailRow(label: 'Lokasi Proyek', value: project.city),
          _DetailRow(label: 'Luas Bangunan', value: project.buildingArea),
          _DetailRow(label: 'Tinggi Bangunan', value: project.buildingHeight),
          _DetailRow(label: 'Target Mulai', value: project.startDate),
        ],
      ),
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
              textAlign: TextAlign.justify,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadFile(String url, String fileName) async {
    if (url.isEmpty) {
      SnackbarUtils.showError('File tidak memiliki URL unduhan yang valid.');
      return;
    }

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      SnackbarUtils.showInfo('Menyimulasikan unduhan file: $fileName');
      final dummyUri = Uri.parse(
        'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
      );
      try {
        if (await canLaunchUrl(dummyUri)) {
          await launchUrl(dummyUri, mode: LaunchMode.externalApplication);
        }
      } catch (_) {}
      return;
    }

    final uri = Uri.parse(url);
    try {
      SnackbarUtils.showInfo('Membuka unduhan untuk $fileName...');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      SnackbarUtils.showError('Tidak dapat mengunduh file: $e');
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
                'File Desain Proyek',
                style: AppTextStyles.heading3.copyWith(
                  fontSize: context.widthPct(0.045).clamp(16.0, 20.0),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              GestureDetector(
                onTap: () => _downloadAllFiles(context, project.files),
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
            (file) => GestureDetector(
              onTap: () => _previewFile(context, file),
              child: FileRow(
                fileName: file.name,
                fileType: file.type,
                fileSize: file.size,
                onDownload: () => _downloadFile(context, file),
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
      backgroundColor: AppColors.surfacePale,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Insight Proyek',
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
              _InsightItem(
                value: '${(project.progressPercent * 100).round()}%',
                label: project.category == 'design_request' ? 'Desain' : 'Konstruksi',
              ),
              SizedBox(width: context.widthPct(0.02)),
              _InsightItem(
                value: '${project.completedMilestones}/${project.totalMilestones}',
                label: 'Milestone',
              ),
              SizedBox(width: context.widthPct(0.02)),
              _InsightItem(
                value: project.timelineStatus,
                label: 'Timeline',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMitraCard(BuildContext context) {
    final mitra = project.mitra;
    final double avatarSize = context.widthPct(0.14).clamp(48.0, 64.0);
    final double nameFontSize = context.widthPct(0.040).clamp(14.0, 18.0);
    final double subFontSize = context.widthPct(0.030).clamp(11.0, 13.0);

    return GestureDetector(
      onTap: () {
        if (mitra.id.isNotEmpty) {
          context.pushNamed(
            'mitra-profile',
            pathParameters: {'professionalId': mitra.id},
            queryParameters: {
              'projectId': project.id,
            },
          );
        }
      },
      child: GlobalCard(
        margin: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
        width: double.infinity,
        backgroundColor: AppColors.surface,
        child: Row(
          children: [
            Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                shape: BoxShape.circle,
                image: DecorationImage(
                  image: NetworkImage(mitra.avatarUrl),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(width: context.widthPct(0.04)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mitra.name,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: nameFontSize,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: context.heightPct(0.005)),
                Row(
                  children: [
                    Text(
                      mitra.isVerified ? 'Mitra Terverifikasi ✓' : 'Mitra',
                      style: GoogleFonts.inter(
                        fontSize: subFontSize,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      ' · ${mitra.location}',
                      style: GoogleFonts.inter(
                        fontSize: subFontSize,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton(BuildContext context) {
    final bool hasSubmittedBid = project.hasSubmittedBid;
    final double btnVertPad = context.heightPct(0.02).clamp(14.0, 20.0);
    final double btnFontSize = context.widthPct(0.045).clamp(16.0, 18.0);

    final String buttonText = isFromRequest
        ? (hasSubmittedBid ? 'Penawaran Sudah Dikirim' : 'Kirim Penawaran')
        : 'Lihat Milestone';

    final VoidCallback? onPressed = (isFromRequest && hasSubmittedBid)
        ? null
        : () {
            if (isFromRequest) {
              context.pushNamed('architect-project-offer', extra: project);
            } else {
              final projectListEntity = ArchitectProjectListEntity(
                id: project.id,
                name: project.title,
                location: project.location,
                startDate:
                    DateTime.tryParse(project.startDate) ?? DateTime.now(),
                clientName: project.client.name,
                clientId: project.client.id,
                totalNilaiKontrak: project.totalNilaiKontrak,
                status: project.status == detail_project_entity.ProjectStatus.ongoing
                    ? ProjectStatus.berjalan
                    : ProjectStatus.selesai,
              );
              context.pushNamed(
                'milestone-architect',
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
        child: SizedBox(
          width: double.infinity,
          child: MainButton(
            text: 'Lihat Progres',
            borderRadius: 24,
            fontSize: btnFontSize,
            padding: EdgeInsets.symmetric(vertical: btnVertPad),
            onPressed: () {
              context.pushNamed(
                'client-milestone',
                pathParameters: {'projectId': project.id},
                extra: {
                  'projectName': project.title,
                  'projectLocation': project.city,
                },
              );
            },
          ),
        ),
      ),
    );
  }

  String? _getStoragePath(String url) {
    final keyword = 'storage_public/';
    final index = url.indexOf(keyword);
    if (index != -index) {
      if (index != -1) {
        return url.substring(index + keyword.length);
      }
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

  void _previewFile(BuildContext context, ArchitectProjectFile file) async {
    final url = file.url;
    final name = file.name;
    final type = file.type.toLowerCase();

    if (url.isEmpty) {
      _showError(context, 'Tautan berkas tidak valid.');
      return;
    }

    _showLoadingDialog(context, 'Mempersiapkan pratinjau...');

    try {
      if (!kIsWeb) {
        final cachedFile = await AttachmentCacheManager.getCachedFile(url, type);
        if (cachedFile != null) {
          final result = await OpenFilex.open(cachedFile.path);
          if (result.type == ResultType.done) {
            Navigator.of(context).pop(); // Dismiss loading
            return;
          }
        }
      }

      final bytes = await _downloadBytes(url, type);

      final lowercaseName = name.toLowerCase();
      final isImage = lowercaseName.endsWith('.jpg') ||
                      lowercaseName.endsWith('.jpeg') ||
                      lowercaseName.endsWith('.png') ||
                      lowercaseName.endsWith('.webp') ||
                      lowercaseName.endsWith('.gif') ||
                      lowercaseName.endsWith('.heic') ||
                      lowercaseName.endsWith('.heif');
      final isVideo = lowercaseName.endsWith('.mp4') ||
                      lowercaseName.endsWith('.mov') ||
                      lowercaseName.endsWith('.avi') ||
                      lowercaseName.endsWith('.mkv') ||
                      lowercaseName.endsWith('.3gp') ||
                      lowercaseName.endsWith('.webm');
      final isPdf = lowercaseName.endsWith('.pdf');
      final isTxt = lowercaseName.endsWith('.txt');

      if (!context.mounted) return;
      Navigator.of(context).pop(); // Dismiss loading

      if (isImage) {
        if (kIsWeb) {
          final blobUrl = await file_helper.createBlobUrlWeb(bytes);
          if (!context.mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FullScreenAttachmentViewer(
                url: blobUrl,
                title: name,
                type: 'image',
              ),
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FullScreenAttachmentViewer(
                url: url,
                title: name,
                type: 'image',
                bytes: bytes,
              ),
            ),
          );
        }
        return;
      }

      if (isVideo) {
        String playUrl = url;
        if (!kIsWeb) {
          final cachedFile = await AttachmentCacheManager.getCachedFile(url, type);
          if (cachedFile != null) {
            playUrl = cachedFile.path;
          }
        }
        if (!context.mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FullScreenAttachmentViewer(
              url: playUrl,
              title: name,
              type: 'video',
            ),
          ),
        );
        return;
      }

      if (isTxt) {
        final text = utf8.decode(bytes, allowMalformed: true);
        _showTextPreviewDialog(context, name, text);
        return;
      }

      if (isPdf) {
        if (kIsWeb) {
          final viewId = 'pdf_preview_${DateTime.now().millisecondsSinceEpoch}';
          await file_helper.previewBlobWeb(bytes, name, viewId);
          if (!context.mounted) return;
          _showWebPdfPreviewDialog(context, name, viewId);
        } else {
          String viewUrl = url;
          final path = _getStoragePath(url);
          if (path != null) {
            try {
              final signedResponse = await Supabase.instance.client.storage
                  .from('storage_public')
                  .createSignedUrl(path, 60);
              viewUrl = signedResponse;
            } catch (_) {}
          }
          if (!context.mounted) return;
          _showNativePdfPreviewDialog(context, name, viewUrl);
        }
        return;
      }

      if (!kIsWeb) {
        final cachedFile = await AttachmentCacheManager.getCachedFile(url, type);
        if (cachedFile != null) {
          final result = await OpenFilex.open(cachedFile.path);
          if (result.type == ResultType.done) {
            return;
          }
        }
      }

      _showError(context, 'Format file ini tidak mendukung pratinjau langsung. Silakan unduh file untuk melihat isinya.');
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }
      debugPrint('Gagal memuat pratinjau file: $e');
      _showError(context, 'Gagal memuat pratinjau file');
    }
  }

  void _downloadFile(BuildContext context, ArchitectProjectFile file) async {
    final url = file.url;
    final name = file.name;
    final type = file.type.toLowerCase();

    if (url.isEmpty) {
      _showError(context, 'Tautan berkas tidak valid.');
      return;
    }

    _showLoadingDialog(context, 'Mengunduh file...');

    try {
      final bytes = await _downloadBytes(url, type);
      
      final uri = Uri.parse(url);
      final filename = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : name;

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
      _showError(context, 'Gagal mengunduh file');
    }
  }

  void _downloadAllFiles(BuildContext context, List<ArchitectProjectFile> files) async {
    final validFiles = files.where((f) => f.url.isNotEmpty).toList();
    if (validFiles.isEmpty) {
      _showError(context, 'Tidak ada berkas valid untuk diunduh.');
      return;
    }

    _showLoadingDialog(context, 'Mengunduh semua berkas...');

    int successCount = 0;
    int failCount = 0;

    for (final file in validFiles) {
      try {
        final bytes = await _downloadBytes(file.url, file.type.toLowerCase());
        final uri = Uri.parse(file.url);
        final filename = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : file.name;
        await file_helper.downloadBlob(bytes, filename);
        successCount++;
      } catch (e) {
        debugPrint('Gagal mengunduh berkas ${file.name}: $e');
        failCount++;
      }
    }

    if (context.mounted) {
      Navigator.of(context).pop(); // Dismiss loading
    }

    if (successCount == validFiles.length) {
      SnackbarUtils.showSuccess('Berhasil mengunduh semua berkas ($successCount berkas).');
    } else if (successCount > 0) {
      SnackbarUtils.showInfo('$successCount berkas berhasil diunduh, $failCount berkas gagal.');
    } else {
      _showError(context, 'Gagal mengunduh semua berkas.');
    }
  }

  void _showTextPreviewDialog(BuildContext context, String filename, String text) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(LucideIcons.fileText, color: AppColors.primary, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCream,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
            ),
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Tutup',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWebPdfPreviewDialog(BuildContext context, String filename, String viewId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          height: MediaQuery.of(context).size.height * 0.7,
          child: HtmlElementView(viewType: viewId),
        ),
      ),
    );
  }

  void _showNativePdfPreviewDialog(BuildContext context, String filename, String signedUrl) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceCream,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pratinjau Dokumen PDF Terbuka',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Silakan ketuk tombol di bawah untuk membaca dokumen ini menggunakan penampil in-app perangkat Anda.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryDark,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Batal',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final uri = Uri.parse(signedUrl);
                await launchUrl(
                  uri,
                  mode: LaunchMode.inAppBrowserView,
                );
              } catch (e) {
                debugPrint('Gagal membuka penampil in-app: $e');
                _showError(context, 'Gagal membuka penampil in-app');
              }
            },
            child: Text(
              'Buka Dokumen',
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    SnackbarUtils.showError(message);
  }
}
