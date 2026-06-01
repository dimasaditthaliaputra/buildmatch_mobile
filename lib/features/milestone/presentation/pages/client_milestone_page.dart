import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/custom_progress_bar.dart';
import '../../../../core/widgets/main_button.dart';
import '../../domain/entities/client_milestone_entity.dart';
import '../bloc/client_milestone_bloc.dart';
import '../bloc/client_milestone_event.dart';
import '../bloc/client_milestone_state.dart';

/// Entry point with BlocProvider
class ClientMilestonePageProvider extends StatelessWidget {
  final String projectId;
  final String projectName;
  final String projectLocation;

  const ClientMilestonePageProvider({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectLocation,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ClientMilestoneBloc>()
        ..add(LoadClientMilestones(projectId: projectId)),
      child: ClientMilestonePage(
        projectId: projectId,
        projectName: projectName,
        projectLocation: projectLocation,
      ),
    );
  }
}

class ClientMilestonePage extends StatefulWidget {
  final String projectId;
  final String projectName;
  final String projectLocation;

  const ClientMilestonePage({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectLocation,
  });

  @override
  State<ClientMilestonePage> createState() => _ClientMilestonePageState();
}

class _ClientMilestonePageState extends State<ClientMilestonePage> {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClientMilestoneBloc, ClientMilestoneState>(
      listener: (context, state) {
        if (state is ClientMilestoneError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is ClientMilestoneLoading ||
            state is ClientMilestoneInitial) {
          return _ClientMilestoneSkeleton(
            projectName: widget.projectName,
            projectLocation: widget.projectLocation,
          );
        }

        if (state is ClientMilestoneError) {
          return _ClientMilestoneError(
            projectName: widget.projectName,
            projectLocation: widget.projectLocation,
            message: state.message,
            onRetry: () {
              context.read<ClientMilestoneBloc>().add(
                    LoadClientMilestones(projectId: widget.projectId),
                  );
            },
          );
        }

        if (state is ClientMilestoneLoaded) {
          if (state.milestones.isEmpty) {
            return _ClientMilestoneEmpty(
              projectName: widget.projectName,
              projectLocation: widget.projectLocation,
            );
          }

          return _ClientMilestoneContent(
            milestones: state.milestones,
            projectId: widget.projectId,
            projectName: widget.projectName,
            projectLocation: widget.projectLocation,
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SKELETON
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneSkeleton extends StatelessWidget {
  final String projectName;
  final String projectLocation;

  const _ClientMilestoneSkeleton({
    required this.projectName,
    required this.projectLocation,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Progres Proyek',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header skeleton
            Container(
              color: AppColors.primary,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlobalSkeleton.text(width: 80, height: 24, borderRadius: 12),
                  const SizedBox(height: 12),
                  GlobalSkeleton.text(width: 200, height: 28),
                  const SizedBox(height: 6),
                  GlobalSkeleton.text(width: 140, height: 16),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlobalSkeleton.text(width: 160, height: 14),
                      GlobalSkeleton.text(width: 50, height: 28),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GlobalSkeleton(width: double.infinity, height: 8, borderRadius: 4),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: GlobalSkeleton(height: 64, borderRadius: 8)),
                      const SizedBox(width: 8),
                      Expanded(child: GlobalSkeleton(height: 64, borderRadius: 8)),
                      const SizedBox(width: 8),
                      Expanded(child: GlobalSkeleton(height: 64, borderRadius: 8)),
                    ],
                  ),
                ],
              ),
            ),
            // Timeline skeleton cards
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlobalSkeleton.text(width: 140, height: 20),
                      GlobalSkeleton.text(width: 100, height: 14),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(
                    4,
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: GlobalSkeleton.card(height: 100),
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
}

// ─────────────────────────────────────────────────────────────────────────────
// ERROR STATE
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneError extends StatelessWidget {
  final String projectName;
  final String projectLocation;
  final String message;
  final VoidCallback onRetry;

  const _ClientMilestoneError({
    required this.projectName,
    required this.projectLocation,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Progres Proyek',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                LucideIcons.wifiOff,
                size: 64,
                color: AppColors.primaryGrey,
              ),
              const SizedBox(height: 16),
              Text(
                'Gagal Memuat Data',
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const SizedBox(height: 24),
              MainButton(text: 'Coba Lagi', onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneEmpty extends StatelessWidget {
  final String projectName;
  final String projectLocation;

  const _ClientMilestoneEmpty({
    required this.projectName,
    required this.projectLocation,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Progres Proyek',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surfacePale,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surfaceCream,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.view_timeline_outlined,
                        size: 72,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Belum ada progres',
                      style: AppTextStyles.heading2.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Milestone project akan muncul di sini',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondaryDark,
                        height: 1.5,
                      ),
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

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: AppColors.primary,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BadgeWidget(
                text: 'PROJEK AKTIF',
                textColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                borderColor: Colors.transparent,
                fontSize: 10,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              const SizedBox(height: 12),
              Text(
                projectName,
                style: AppTextStyles.heading1.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    projectLocation,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONTENT (DATA LOADED)
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneContent extends StatelessWidget {
  final List<ClientMilestoneEntity> milestones;
  final String projectId;
  final String projectName;
  final String projectLocation;

  const _ClientMilestoneContent({
    required this.milestones,
    required this.projectId,
    required this.projectName,
    required this.projectLocation,
  });

  @override
  Widget build(BuildContext context) {
    final completed = milestones.where((m) => m.isCompleted).length;
    final total = milestones.length;
    final overallPct = total > 0 ? completed / total : 0.0;

    final inProgress = milestones.where((m) => m.isInProgress || m.isUnderReview);
    final pending = milestones.where((m) => m.isPending);

    final activeMilestone = inProgress.isNotEmpty
        ? inProgress.first
        : (pending.isNotEmpty ? pending.first : milestones.last);

    final remaining = total - completed;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Progres Proyek',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── HEADER ORANGE ──────────────────────────────────────────────
            _buildHeaderOrange(context, activeMilestone),

            // ── PROGRESS STRIP ─────────────────────────────────────────────
            _buildProgressStrip(context, overallPct, completed, total, remaining),

            const SizedBox(height: 20),

            // ── MILESTONE CARDS ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Timeline Milestone',
                        style: AppTextStyles.heading3.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          context.pushNamed(
                            'client-milestone-timeline',
                            extra: {
                              'projectId': projectId,
                              'projectName': projectName,
                              'projectLocation': projectLocation,
                              'milestones': milestones,
                            },
                          );
                        },
                        child: Text(
                          'Lihat Semua Timeline',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildMilestoneList(context),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderOrange(
    BuildContext context,
    ClientMilestoneEntity active,
  ) {
    final label = active.isCompleted
        ? 'SEMUA SELESAI'
        : 'FASE AKTIF: ${active.title.toUpperCase()}';

    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BadgeWidget(
            text: 'PROJEK AKTIF',
            textColor: Colors.white,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            borderColor: Colors.transparent,
            fontSize: 10,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          ),
          const SizedBox(height: 12),
          Text(
            projectName,
            style: AppTextStyles.heading1.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  color: Colors.white, size: 16),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  projectLocation,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildProgressStrip(
    BuildContext context,
    double pct,
    int completed,
    int total,
    int remaining,
  ) {
    final pctText = '${(pct * 100).toStringAsFixed(0)}%';

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KESELURUHAN PROGRES',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMid,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$completed dari $total fase selesai',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                ],
              ),
              Text(
                pctText,
                style: AppTextStyles.heading2.copyWith(
                  color: AppColors.textMid,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          CustomProgressBar(
            percent: pct,
            height: 8,
            borderRadius: 8,
            backgroundColor: AppColors.surfaceSoft,
            progressColor: AppColors.primary,
          ),
          const SizedBox(height: 20),
          // Summary chips
          Row(
            children: [
              Expanded(
                child: _buildSummaryChip(
                  label: 'SELESAI',
                  value: '$completed Fase',
                  isPrimary: false,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryChip(
                  label: 'BERJALAN',
                  value: milestones
                      .where((m) => m.isInProgress || m.isUnderReview)
                      .length
                      .toString(),
                  isPrimary: false,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryChip(
                  label: 'SISA FASE',
                  value: '$remaining Fase',
                  isPrimary: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryChip({
    required String label,
    required String value,
    required bool isPrimary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isPrimary ? AppColors.primary : AppColors.surfaceCream,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: isPrimary ? Colors.white : AppColors.textDark,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isPrimary ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneList(BuildContext context) {
    // Show up to 3 latest/active milestones in main page
    final preview = milestones.take(3).toList();
    return Column(
      children: List.generate(preview.length, (i) {
        final m = preview[i];
        final isLast = i == preview.length - 1;
        return _ClientMilestoneCard(
          milestone: m,
          index: i + 1,
          isLast: isLast,
          showGradientLine: !isLast &&
              m.isInProgress &&
              (preview.length > i + 1) &&
              preview[i + 1].isPending,
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SINGLE MILESTONE CARD
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneCard extends StatelessWidget {
  final ClientMilestoneEntity milestone;
  final int index;
  final bool isLast;
  final bool showGradientLine;

  const _ClientMilestoneCard({
    required this.milestone,
    required this.index,
    required this.isLast,
    this.showGradientLine = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Timeline vertical line
        if (!isLast)
          Positioned(
            left: 14,
            top: 36,
            bottom: 0,
            child: Container(
              width: 3,
              decoration: _lineDecoration(),
            ),
          ),
        // Timeline icon
        Positioned(left: 3, top: 12, child: _buildIcon()),
        // Card content
        Padding(
          padding: const EdgeInsets.only(left: 42, bottom: 20),
          child: GlobalCard(
            width: null,
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(14),
            backgroundColor: milestone.isPending
                ? AppColors.primaryLightGrey
                : AppColors.surface,
            borderRadius: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        milestone.title,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.primaryBlack,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  milestone.description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textDark,
                    fontSize: 12,
                  ),
                ),
                if (milestone.isCompleted || milestone.isInProgress) ...[
                  const SizedBox(height: 8),
                  CustomProgressBar(
                    percent: milestone.isCompleted ? 1.0 : 0.4,
                    height: 5,
                    borderRadius: 8,
                    backgroundColor: AppColors.surfaceSoft,
                    progressColor: milestone.isCompleted
                        ? AppColors.success
                        : AppColors.primary,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    milestone.isCompleted ? '100% - Selesai' : '40% - Sedang berjalan',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
                // Due date
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      LucideIcons.calendar,
                      size: 12,
                      color: AppColors.textSecondaryDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Target: ${milestone.dueDate}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondaryDark,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIcon() {
    if (milestone.isCompleted) {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.success,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: Colors.white, size: 14),
      );
    } else if (milestone.isInProgress || milestone.isUnderReview) {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            '$index',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    } else {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.primaryLightGrey,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryGrey, width: 1.5),
        ),
      );
    }
  }

  Widget _buildStatusBadge() {
    final Color text;
    final Color bg;
    final String label;

    if (milestone.isCompleted) {
      text = AppColors.success;
      bg = AppColors.successBackground;
      label = 'Selesai';
    } else if (milestone.isInProgress) {
      text = AppColors.textOrangeSecondary;
      bg = AppColors.surfaceCream;
      label = 'Berjalan';
    } else if (milestone.isUnderReview) {
      text = Colors.blue;
      bg = Colors.blue.withValues(alpha: 0.1);
      label = 'Ditinjau';
    } else if (milestone.isRejected) {
      text = AppColors.error;
      bg = AppColors.error.withValues(alpha: 0.1);
      label = 'Ditolak';
    } else {
      text = AppColors.textLight;
      bg = AppColors.primaryUltraGrey;
      label = 'Menunggu';
    }

    return BadgeWidget(
      text: label,
      textColor: text,
      backgroundColor: bg,
      borderColor: Colors.transparent,
      fontSize: 10,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  BoxDecoration _lineDecoration() {
    if (showGradientLine) {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primary, AppColors.primaryLightGrey],
        ),
      );
    }
    Color lineColor;
    if (milestone.isCompleted) {
      lineColor = AppColors.success;
    } else if (milestone.isInProgress || milestone.isUnderReview) {
      lineColor = AppColors.primaryLight;
    } else {
      lineColor = AppColors.primaryLightGrey;
    }
    return BoxDecoration(color: lineColor);
  }
}
