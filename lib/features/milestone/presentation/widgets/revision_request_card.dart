import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/main_button.dart';

class RevisionRequestCard extends StatelessWidget {
  final String title;
  final String description;
  final VoidCallback onChatPressed;
  final VoidCallback onRevisionCompleted;
  final bool isLoading;
  final bool isRejected;

  const RevisionRequestCard({
    super.key,
    required this.title,
    required this.description,
    required this.onChatPressed,
    required this.onRevisionCompleted,
    this.isLoading = false,
    this.isRejected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isRejected ? Colors.grey.shade100 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isRejected ? Colors.grey.shade300 : Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isRejected ? Icons.cancel_outlined : Icons.warning_amber_rounded, 
                color: isRejected ? Colors.grey.shade600 : Colors.red.shade700
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isRejected ? 'Revisi Ditolak' : title,
                  style: AppTextStyles.heading3.copyWith(
                    color: isRejected ? Colors.grey.shade800 : Colors.red.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isRejected ? Colors.grey.shade700 : Colors.red.shade800,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: MainButton(
                    text: 'Chat',
                    icon: Icons.chat_bubble_outline,
                    backgroundColor: Colors.white,
                    textColor: AppColors.primary,
                    fontSize: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    onPressed: onChatPressed,
                  ),
                ),
              ),
              if (!isRejected) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: MainButton(
                    text: isLoading ? 'Memproses...' : 'Selesai',
                    icon: isLoading ? Icons.hourglass_empty : Icons.check_circle_outline,
                    backgroundColor: isLoading ? Colors.grey : AppColors.primary,
                    fontSize: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    onPressed: isLoading ? null : onRevisionCompleted,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
