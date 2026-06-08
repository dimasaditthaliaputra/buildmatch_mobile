import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/cached_avatar.dart';

/// Displays the user avatar (header section of Setting page).
class SettingProfileHeaderWidget extends StatelessWidget {
  final String? avatarUrl;
  final String displayName;
  final int? roleId;

  const SettingProfileHeaderWidget({
    super.key,
    this.avatarUrl,
    required this.displayName,
    required this.roleId,
  });

  @override
  Widget build(BuildContext context) {
    final double avatarRadius = context.widthPct(0.15).clamp(48.0, 72.0);

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: CachedAvatar(
            imageUrl: avatarUrl,
            size: avatarRadius * 2,
            borderWidth: 4,
            borderColor: AppColors.surface,
          ),
        ),
        const SizedBox(height: 12),

        Text(
          displayName.isEmpty ? 'Pengguna' : displayName,
          style: AppTextStyles.heading3.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),

        Text(
          _roleLabel(roleId),
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondaryDark,
          ),
        ),
      ],
    );
  }

  String _roleLabel(int? role) {
    switch (role) {
      case 3:
        return 'Arsitek';
      case 4:
        return 'Kontraktor';
      default:
        return 'Klien';
    }
  }
}
