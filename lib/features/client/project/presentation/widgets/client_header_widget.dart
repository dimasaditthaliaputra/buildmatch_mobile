import 'package:buildmatch_mobile/core/utils/screen_size.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/cached_avatar.dart';

class ClientHeaderWidget extends StatelessWidget {
  final String clientName;
  final String greeting;
  final String? avatarUrl;
  final VoidCallback? onNotificationTap;
  final bool hasUnreadNotification;

  const ClientHeaderWidget({
    super.key,
    required this.clientName,
    required this.greeting,
    this.avatarUrl,
    this.onNotificationTap,
    this.hasUnreadNotification = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          _buildAvatar(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: AppTextStyles.heading2.copyWith(
                    color: AppColors.textLight,
                    fontWeight: FontWeight.w800,
                    fontSize: context.widthPct(0.12).clamp(14.0,18.0),
                  ),
                ),
                Text(
                  clientName,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textLight,
                    fontWeight: FontWeight.w600,
                    fontSize: context.widthPct(0.12).clamp(12.0, 16.0),
                  ),
                ),
              ],
            ),
          ),
          _buildNotificationButton(),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return CachedAvatar(
      imageUrl: avatarUrl,
      size: 44,
      borderWidth: 2,
      borderColor: AppColors.textLight.withOpacity(0.5),
    );
  }

  Widget _buildNotificationButton() {
    return GestureDetector(
      onTap: onNotificationTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Icon(
              LucideIcons.bell,
              color: AppColors.textLight,
              size: 24,
            ),
          ),
          if (hasUnreadNotification)
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.transparent,
                    width: 0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
