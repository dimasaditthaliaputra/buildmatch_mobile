import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/custom_progress_bar.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../domain/entities/client_milestone_entity.dart';

/// Halaman Timeline lengkap semua milestone klien.
/// Menerima data milestones yang sudah di-load dari halaman sebelumnya
/// via GoRouter extra parameter.
class ClientMilestoneTimelinePage extends StatelessWidget {
  final String projectId;
  final String projectName;
  final String projectLocation;
  final List<ClientMilestoneEntity> milestones;

  const ClientMilestoneTimelinePage({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectLocation,
    required this.milestones,
  });

  @override
  Widget build(BuildContext context) {
    final completed = milestones.where((m) => m.isCompleted).length;
    final total = milestones.length;
    final overallPct = total > 0 ? completed / total : 0.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Semua Timeline',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── PROGRESS SUMMARY HEADER ─────────────────────────────────
            _buildProgressHeader(context, overallPct, completed, total),

            const SizedBox(height: 20),

            // ── TIMELINE LABEL ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Seluruh Fase Proyek',
                    style: AppTextStyles.heading3.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$completed dari $total fase telah selesai',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Full timeline list
                  _buildFullTimeline(context),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressHeader(
    BuildContext context,
    double pct,
    int completed,
    int total,
  ) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Project info
          Text(
            projectName,
            style: AppTextStyles.heading3.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.textSecondaryDark,
                size: 14,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  projectLocation,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progres Keseluruhan',
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMid,
                ),
              ),
              Text(
                '${(pct * 100).toStringAsFixed(0)}%',
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CustomProgressBar(
            percent: pct,
            height: 10,
            borderRadius: 8,
            backgroundColor: AppColors.surfaceSoft,
            progressColor: AppColors.primary,
          ),
          const SizedBox(height: 16),
          // Status legend
          Row(
            children: [
              _buildLegendDot(AppColors.success, 'Selesai'),
              const SizedBox(width: 16),
              _buildLegendDot(AppColors.primary, 'Berjalan'),
              const SizedBox(width: 16),
              _buildLegendDot(AppColors.primaryLightGrey, 'Menunggu'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondaryDark,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildFullTimeline(BuildContext context) {
    return Column(
      children: List.generate(milestones.length, (i) {
        final m = milestones[i];
        final isLast = i == milestones.length - 1;
        final showGradient = !isLast &&
            (m.isInProgress || m.isUnderReview) &&
            milestones[i + 1].isPending;

        return _TimelineItem(
          milestone: m,
          index: i + 1,
          isLast: isLast,
          showGradientLine: showGradient,
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TIMELINE ITEM (full detail version)
// ─────────────────────────────────────────────────────────────────────────────

class _TimelineItem extends StatelessWidget {
  final ClientMilestoneEntity milestone;
  final int index;
  final bool isLast;
  final bool showGradientLine;

  const _TimelineItem({
    required this.milestone,
    required this.index,
    required this.isLast,
    this.showGradientLine = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Vertical line
        if (!isLast)
          Positioned(
            left: 14,
            top: 36,
            bottom: 0,
            child: Container(width: 3, decoration: _lineDecoration()),
          ),
        // Icon
        Positioned(left: 3, top: 12, child: _buildIcon()),
        // Card
        Padding(
          padding: const EdgeInsets.only(left: 42, bottom: 24),
          child: GlobalCard(
            width: null,
            margin: EdgeInsets.zero,
            padding: EdgeInsets.zero,
            backgroundColor: milestone.isPending
                ? AppColors.primaryLightGrey
                : AppColors.surface,
            borderRadius: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title + badge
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
                      // Progress bar for active
                      if (milestone.isCompleted || milestone.isInProgress) ...[
                        const SizedBox(height: 10),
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
                          milestone.isCompleted
                              ? '100% · Selesai'
                              : '40% · Sedang dikerjakan',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      // Report notes (only if available)
                      if (milestone.reportNotes != null &&
                          milestone.reportNotes!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surfacePale,
                            borderRadius: BorderRadius.circular(8),
                            border: const Border(
                              left: BorderSide(
                                color: AppColors.primary,
                                width: 3,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                LucideIcons.clipboardList,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  milestone.reportNotes!,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textDark,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // Attachment photos
                      if (milestone.attachmentUrls.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Bukti Foto',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 64,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            shrinkWrap: true,
                            itemCount: milestone.attachmentUrls.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  milestone.attachmentUrls[idx],
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 64,
                                    height: 64,
                                    color: AppColors.surfaceCream,
                                    child: const Icon(
                                      LucideIcons.image,
                                      color: AppColors.primaryGrey,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      // Due date
                      const SizedBox(height: 8),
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
                // Payment strip (if has amount)
                if (milestone.amountDue > 0) _buildPaymentStrip(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentStrip() {
    return Container(
      width: double.infinity,
      color: AppColors.surfaceCream,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              LucideIcons.banknote,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Termin Pembayaran',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
                Text(
                  _formatCurrency(milestone.amountDue),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          BadgeWidget(
            text: milestone.isCompleted ? 'Lunas' : 'Menunggu',
            textColor: milestone.isCompleted ? AppColors.success : AppColors.primary,
            backgroundColor: milestone.isCompleted
                ? AppColors.successBackground
                : AppColors.surfaceSoft,
            borderColor: Colors.transparent,
            fontSize: 10,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          ),
        ],
      ),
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

  String _formatCurrency(double amount) {
    if (amount >= 1000000000) {
      return 'Rp ${(amount / 1000000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(0)}jt';
    } else if (amount >= 1000) {
      return 'Rp ${(amount / 1000).toStringAsFixed(0)}rb';
    }
    return 'Rp ${amount.toStringAsFixed(0)}';
  }
}
