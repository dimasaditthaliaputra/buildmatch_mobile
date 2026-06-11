import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:buildmatch_mobile/core/theme/app_colors.dart';
import 'package:buildmatch_mobile/core/theme/app_text_styles.dart';
import 'package:buildmatch_mobile/core/utils/idr_formatter.dart';
import '../../../domain/entities/architect_dashboard_entity.dart';
import 'package:buildmatch_mobile/core/widgets/section_header.dart';
import 'package:buildmatch_mobile/core/widgets/badge_widget.dart';
import 'project_card.dart'; 

class ProjectListingSection extends StatelessWidget {
  final List<ProjectListingEntity> listings;
  final VoidCallback? onSeeAll;
  final Function(ProjectListingEntity)? onDetailTap;

  const ProjectListingSection({
    super.key,
    required this.listings,
    this.onSeeAll,
    this.onDetailTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SectionHeader(
          title: 'Daftar Proyek', 
          actionText: 'LIHAT SEMUA',
          onActionTap: () {
            context.push('/architect-proyek-requests');
          },
        ),
        const SizedBox(height: 14),
        if (listings.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.folder_off_outlined,
                  size: 48,
                  color: AppColors.primaryGrey.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 12),
                Text(
                  'Belum Ada Penawaran Proyek',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Proyek penawaran baru akan muncul di sini.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...listings.map(
            (listing) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: ProjectListingCard(
                listing: listing,
                onDetailTap: onDetailTap != null ? () => onDetailTap!(listing) : null,
              ),
            ),
          ),
      ],
    );
  }
}

class ProjectListingCard extends StatelessWidget {
  final ProjectListingEntity listing;
  final VoidCallback? onDetailTap;

  const ProjectListingCard({
    super.key,
    required this.listing,
    this.onDetailTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ProjectCard(
        onTap: onDetailTap, 
        infoItems: [
          AppCardInfo(
            label: 'Rentang Harga',
            value: IdrFormatter.formatRupiahRange(
              listing.minPrice,
              listing.maxPrice,
            ),
          ),
          AppCardInfo(
            label: 'Luas Bangunan',
            value: '${listing.buildingArea.toInt()} m²',
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.name,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        listing.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w500,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                if (listing.isNew)
                  BadgeWidget(
                    text: 'New', 
                    textColor: AppColors.primary, 
                    backgroundColor: AppColors.primary.withOpacity(0.12), 
                    borderColor: AppColors.primary.withOpacity(0.4)
                  )   
              ],
            ),
            const SizedBox(height: 20), 
          ],
        ),
      ),
    );
  }
}