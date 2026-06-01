import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/global_card.dart';
import '../../../../../core/widgets/badge_widget.dart';

class ClientActionCardsWidget extends StatelessWidget {
  final VoidCallback? onDesainBaru;
  final VoidCallback? onCariKontraktor;
  final VoidCallback? onListPenawaran;
  final VoidCallback? onProyekBerjalan;

  const ClientActionCardsWidget({
    super.key,
    this.onDesainBaru,
    this.onCariKontraktor,
    this.onListPenawaran,
    this.onProyekBerjalan,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.widthPct(0.044).clamp(12.0, 16.0),
      ),
      child: Column(
        children: [
          // Parent Card Putih menggunakan GlobalCard
          GlobalCard(
            width: double.infinity,
            padding: EdgeInsets.all(
              context.widthPct(0.033).clamp(8.0, 12.0),
            ),
            borderRadius: context.widthPct(0.066).clamp(16.0, 24.0),
            margin: EdgeInsets.zero,
            boxShadow: [
              BoxShadow(
                color: AppColors.shadowDark.withOpacity(0.08),
                blurRadius: context.widthPct(0.055).clamp(16.0, 20.0),
                offset: Offset(0, context.widthPct(0.022).clamp(4.0, 8.0)),
              ),
            ],
            child: Column(
              children: [
                _buildMainActionCard(
                  context,
                  tag: 'Butuh Desain',
                  title: 'Mulai Desain Baru',
                  subtitle: 'Konsultasi sekarang',
                  onTap: onDesainBaru,
                  isPrimary: true,
                ),
                SizedBox(height: context.widthPct(0.033).clamp(8.0, 12.0)),
                _buildMainActionCard(
                  context,
                  tag: 'Sudah Punya Desain',
                  title: 'Cari Kontraktor',
                  subtitle: 'Lihat Rekomendasi',
                  onTap: onCariKontraktor,
                  isPrimary: false,
                ),
              ],
            ),
          ),
          SizedBox(height: context.widthPct(0.044).clamp(12.0, 16.0)),
          // Bottom two small shortcut cards menggunakan GlobalCard
          Row(
            children: [
              Expanded(
                child: _buildShortcutCard(
                  context,
                  label: 'Lihat List\nPenawaran',
                  onTap: onListPenawaran,
                ),
              ),
              SizedBox(width: context.widthPct(0.033).clamp(8.0, 12.0)),
              Expanded(
                child: _buildShortcutCard(
                  context,
                  label: 'Lihat List Proyek Yang\nSedang Berjalan',
                  onTap: onProyekBerjalan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainActionCard(
    BuildContext context, {
    required String tag,
    required String title,
    required String subtitle,
    required bool isPrimary,
    VoidCallback? onTap,
  }) {
    return GlobalCard(
      width: double.infinity,
      padding: EdgeInsets.all(
        context.widthPct(0.055).clamp(16.0, 20.0),
      ),
      backgroundColor: isPrimary ? AppColors.primary : AppColors.surfaceSoft,
      borderRadius: context.widthPct(0.055).clamp(16.0, 20.0),
      margin: EdgeInsets.zero,
      boxShadow: const [], // Flat color di dalam parent card
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag Badge menggunakan BadgeWidget global
          BadgeWidget(
            text: tag,
            textColor: isPrimary ? AppColors.textLight : AppColors.textBrown,
            backgroundColor: isPrimary ? AppColors.primaryMedium : AppColors.surfaceUltraLightBeige,
            borderColor: Colors.transparent,
            fontSize: context.widthPct(0.027).clamp(8.0, 10.0),
            padding: EdgeInsets.symmetric(
              horizontal: context.widthPct(0.033).clamp(8.0, 12.0),
              vertical: context.widthPct(0.016).clamp(4.0, 6.0),
            ),
          ),
          SizedBox(height: context.widthPct(0.033).clamp(8.0, 12.0)),
          // Title
          Text(
            title,
            style: AppTextStyles.heading2.copyWith(
              color: isPrimary ? AppColors.textLight : AppColors.textBrown,
              fontWeight: FontWeight.w800,
              fontSize: context.widthPct(0.066).clamp(18.0, 24.0),
              letterSpacing: -0.5,
            ),
          ),
          SizedBox(height: context.widthPct(0.044).clamp(12.0, 16.0)),
          // Horizontal Divider Line
          Container(
            height: context.widthPct(0.003).clamp(0.5, 1.0),
            width: double.infinity,
            color: isPrimary
                ? AppColors.textLight.withOpacity(0.2)
                : AppColors.textBrown.withOpacity(0.15),
          ),
          SizedBox(height: context.widthPct(0.044).clamp(12.0, 16.0)),
          // Subtitle with Arrow Icon
          Row(
            children: [
              Expanded(
                child: Text(
                  subtitle,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isPrimary
                        ? AppColors.textLight.withOpacity(0.9)
                        : AppColors.textBrown,
                    fontWeight: FontWeight.w700,
                    fontSize: context.widthPct(0.036).clamp(11.0, 13.0),
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: context.widthPct(0.044).clamp(14.0, 16.0),
                color: isPrimary ? AppColors.textLight : AppColors.textBrown,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutCard(
    BuildContext context, {
    required String label,
    VoidCallback? onTap,
  }) {
    return GlobalCard(
      height: context.widthPct(0.29).clamp(120.0, 130.0),
      padding: EdgeInsets.all(
        context.widthPct(0.038).clamp(10.0, 14.0),
      ),
      margin: EdgeInsets.zero,
      backgroundColor: AppColors.surfaceCream,
      borderRadius: context.widthPct(0.044).clamp(12.0, 16.0),
      boxShadow: const [], // flat border style
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: (context.widthPct(1.0) * 0.0384).clamp(11.0, 13.0),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: context.widthPct(0.088).clamp(28.0, 32.0),
              height: context.widthPct(0.088).clamp(28.0, 32.0),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
              ),
              child: Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.textLight,
                size: context.widthPct(0.044).clamp(14.0, 16.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
