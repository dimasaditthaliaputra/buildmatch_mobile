import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../domain/entities/project_offer_entity.dart';
import '../bloc/project_offers_bloc.dart';
import '../bloc/project_offers_event.dart';
import '../bloc/project_offers_state.dart';

class OfferCardWidget extends StatelessWidget {
  final ProjectOfferEntity offer;
  final String projectId;
  final VoidCallback onProfileTap;

  const OfferCardWidget({
    super.key,
    required this.offer,
    required this.projectId,
    required this.onProfileTap,
  });

  String _formatBudget(int? min, int? max) {
    if (min == null && max == null) return '-';
    final fmt = NumberFormat.compactCurrency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    if (min != null && max != null) return '${fmt.format(min)} – ${fmt.format(max)}';
    if (min != null) return 'Min ${fmt.format(min)}';
    return 'Maks ${fmt.format(max)}';
  }

  String _formatReviews(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K Ulasan';
    return '$count Ulasan';
  }

  Color _statusColor(ProjectBidStatus status) {
    switch (status) {
      case ProjectBidStatus.accepted:
        return AppColors.primaryGreen;
      case ProjectBidStatus.rejected:
        return AppColors.error;
      default:
        return AppColors.primaryGrey;
    }
  }

  String _statusLabel(ProjectBidStatus status) {
    switch (status) {
      case ProjectBidStatus.accepted:
        return 'Diterima';
      case ProjectBidStatus.rejected:
        return 'Ditolak';
      default:
        return 'Menunggu';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArchitect = offer.role == ProjectOfferRole.architect;
    final roleText = isArchitect ? 'ARSITEK' : 'KONTRAKTOR';
    final roleColor = isArchitect ? AppColors.textOrangeDark : AppColors.contractorPrimary;
    final roleBgColor = isArchitect ? AppColors.surfaceSoft : AppColors.contractorBg;

    final double padAll = context.widthPct(0.05).clamp(16.0, 20.0);
    final double avatarRadius = context.widthPct(0.07).clamp(24.0, 32.0);
    final double iconSize = context.widthPct(0.04).clamp(14.0, 18.0);

    final isAccepted = offer.status == ProjectBidStatus.accepted;

    return Container(
      margin: EdgeInsets.only(bottom: context.heightPct(0.02).clamp(12.0, 20.0)),
      padding: EdgeInsets.all(padAll),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: isAccepted
            ? Border.all(color: AppColors.primaryGreen, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: Avatar, Nama, Badge Role + Status ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: avatarRadius,
                backgroundColor: AppColors.primaryLightGrey,
                backgroundImage: offer.avatarUrl != null && offer.avatarUrl!.isNotEmpty
                    ? NetworkImage(offer.avatarUrl!)
                    : null,
                child: offer.avatarUrl == null || offer.avatarUrl!.isEmpty
                    ? Icon(LucideIcons.user, color: AppColors.primaryGrey, size: avatarRadius)
                    : null,
              ),
              SizedBox(width: context.widthPct(0.04)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            offer.professionalName,
                            style: AppTextStyles.heading3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: context.widthPct(0.02)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.widthPct(0.025).clamp(8.0, 12.0),
                            vertical: context.heightPct(0.005).clamp(3.0, 5.0),
                          ),
                          decoration: BoxDecoration(
                            color: roleBgColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            roleText,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: roleColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.heightPct(0.006)),
                    Row(
                      children: [
                        Icon(LucideIcons.star, color: AppColors.warning, size: iconSize),
                        SizedBox(width: context.widthPct(0.01)),
                        Text(
                          offer.averageRating > 0
                              ? offer.averageRating.toStringAsFixed(1)
                              : 'Baru',
                          style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
                        ),
                        SizedBox(width: context.widthPct(0.03)),
                        Icon(LucideIcons.messageSquare, color: AppColors.primaryBlue, size: iconSize),
                        SizedBox(width: context.widthPct(0.01)),
                        Text(
                          _formatReviews(offer.totalReviews),
                          style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
                        ),
                        const Spacer(),
                        // Status Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _statusColor(offer.status).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _statusLabel(offer.status),
                            style: AppTextStyles.labelSmall.copyWith(
                              color: _statusColor(offer.status),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: context.heightPct(0.025)),

          // ── Budget & Estimasi ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Penawaran Harga',
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondaryDark),
                    ),
                    SizedBox(height: 4),
                    Text(
                      _formatBudget(offer.budgetMin, offer.budgetMax),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (offer.estimatedDurationDays != null) ...[
                SizedBox(width: context.widthPct(0.04)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estimasi',
                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondaryDark),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '${offer.estimatedDurationDays} Hari',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          // ── Pesan / Cover Letter ──
          if (offer.coverLetter != null && offer.coverLetter!.isNotEmpty) ...[
            SizedBox(height: context.heightPct(0.02)),
            Text(
              'Pesan Penawaran',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: context.heightPct(0.008)),
            Text(
              offer.coverLetter!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryDark,
                height: 1.5,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          SizedBox(height: context.heightPct(0.025)),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onProfileTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: offer.status == ProjectBidStatus.accepted
                    ? AppColors.primaryGreen
                    : AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                offer.status == ProjectBidStatus.accepted
                    ? 'Terpilih (Lihat Profil)'
                    : 'Lihat Profil',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
