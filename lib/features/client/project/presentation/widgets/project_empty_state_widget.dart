import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

class ProjectEmptyStateWidget extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isCompact;

  const ProjectEmptyStateWidget({
    super.key,
    required this.title,
    required this.subtitle,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_off_outlined,
            size: isCompact ? 56 : 80,
            color: AppColors.primaryGrey.withValues(alpha: 0.5),
          ),
          SizedBox(height: isCompact ? 16 : 24),
          Text(
            title,
            style: AppTextStyles.heading3.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: isCompact ? 16 : 20,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: isCompact ? 4 : 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isCompact ? 24.0 : 0),
            child: Text(
              subtitle,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryDark,
                fontSize: isCompact ? 12 : 14,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
