import 'package:buildmatch_mobile/features/architect/domain/entities/Architect_project_detail_entity.dart';
import 'package:buildmatch_mobile/features/architect/domain/entities/architect_project_list_entity.dart';
import 'package:buildmatch_mobile/features/architect/domain/entities/architect_project_entity.dart' as detail_project_entity;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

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

import '../bloc/architect_project_detail_bloc.dart';
import '../bloc/architect_project_detail_event.dart';
import '../bloc/architect_project_detail_state.dart';

import '../widgets/project/detail_row.dart';
import '../widgets/project/insight_item.dart';

class ArchitectProjectDetailPage extends StatelessWidget {
  final String projectId;
  final bool isFromRequest;

  const ArchitectProjectDetailPage({
    super.key,
    required this.projectId,
    this.isFromRequest = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<ArchitectProjectDetailBloc>()
            ..add(LoadArchitectProjectDetail(projectId)),
      child: _ArchitectProjectDetailPage(isFromRequest: isFromRequest),
    );
  }
}

class _ArchitectProjectDetailPage extends StatelessWidget {
  final bool isFromRequest;

  const _ArchitectProjectDetailPage({required this.isFromRequest});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ArchitectProjectDetailBloc, ArchitectProjectDetailState>(
      builder: (context, state) {
        // Tampilkan Skeleton saat loading
        if (state.isLoading) {
          return _buildSkeleton(context);
        }

        if (state.project == null) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: Text('Proyek tidak ditemukan')),
          );
        }

        return _ArchitectProjectDetailContent(
          project: state.project!,
          isFromRequest: isFromRequest,
        );
      },
    );
  }

  Widget _buildSkeleton(BuildContext context) {
    final double heroHeight = context.heightPct(0.30).clamp(200.0, 320.0);
    final double bottomButtonHeight = context.heightPct(0.11).clamp(80.0, 110.0);
    final double cardMargin = context.widthPct(0.05);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
               
                GlobalSkeleton.card(
                  width: double.infinity,
                  height: heroHeight,
                  borderRadius: 0,
                ),
                SizedBox(height: context.heightPct(0.02)),
                
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.04)),
                  child: Row(
                    children: List.generate(4, (index) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.01)),
                        child: GlobalSkeleton.card(height: 60, borderRadius: 10),
                      ),
                    )),
                  ),
                ),
                SizedBox(height: context.heightPct(0.02)),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: cardMargin),
                  child: GlobalSkeleton.card(height: 220, borderRadius: 16),
                ),
                SizedBox(height: context.heightPct(0.02)),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: cardMargin),
                  child: GlobalSkeleton.card(height: 140, borderRadius: 16),
                ),
                SizedBox(height: context.heightPct(0.02)),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: cardMargin),
                  child: GlobalSkeleton.card(height: 160, borderRadius: 16),
                ),
                SizedBox(height: context.heightPct(0.02)),
                
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: cardMargin),
                  child: Row(
                    children: [
                      GlobalSkeleton.avatar(size: context.widthPct(0.14).clamp(48.0, 64.0)),
                      SizedBox(width: context.widthPct(0.04)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GlobalSkeleton.text(width: 150, height: 18),
                            const SizedBox(height: 8),
                            GlobalSkeleton.text(width: 200, height: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                SizedBox(height: bottomButtonHeight + 20),
              ],
            ),
          ),
          
          Positioned(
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
                  child: GlobalSkeleton.card(height: 56, borderRadius: 24),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchitectProjectDetailContent extends StatelessWidget {
  final ArchitectProjectDetailEntity project;
  final bool isFromRequest;

  const _ArchitectProjectDetailContent({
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
                    _downloadFile(file.url, file.name);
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
              onDownload: () => _downloadFile(file.url, file.name),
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
                Row(
                  children: [
                    Text(
                      client.isVerified ? 'Klien Terverifikasi ✓' : 'Klien',
                      style: GoogleFonts.inter(
                        fontSize: subFontSize,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        ' · ${client.location}',
                        style: GoogleFonts.inter(
                          fontSize: subFontSize,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
                backgroundColor: (isFromRequest && hasSubmittedBid)
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}