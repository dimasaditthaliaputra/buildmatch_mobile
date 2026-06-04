import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../config/injection_container.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../core/widgets/global_skeleton.dart';
import '../../../../../core/widgets/global_text_field.dart';
import '../../../../../core/widgets/file_upload_widget.dart';
import '../../../../../core/widgets/main_button.dart';
import '../../../../../core/utils/snackbar_utils.dart';
import '../bloc/form_rating_bloc.dart';
import '../bloc/form_rating_event.dart';
import '../bloc/form_rating_state.dart';
import '../widgets/star_rating_widget.dart';

class FormRatingPage extends StatelessWidget {
  final String clientId;
  final String clientName;
  final String? clientImageUrl;
  final String? role;

  const FormRatingPage({
    super.key,
    required this.clientId,
    required this.clientName,
    this.clientImageUrl,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<FormRatingBloc>()
        ..add(
          LoadFormRatingData(
            clientId: clientId,
            clientName: clientName,
            clientImageUrl: clientImageUrl,
            role: role, 
          ),
        ),
      child: const _FormRatingView(),
    );
  }
}

class _FormRatingView extends StatefulWidget {
  const _FormRatingView();

  @override
  State<_FormRatingView> createState() => _FormRatingViewState();
}

class _FormRatingViewState extends State<_FormRatingView> {
  final TextEditingController _descController = TextEditingController();

  String _getRatingLabel(String role) {
    final r = role.toLowerCase();
    if (r == 'contractor' || r == 'contractor_vendor' || r == 'kontraktor') {
      return 'Rating Kontraktor';
    } else if (r == 'architect' || r == 'arsitek') {
      return 'Rating Arsitek';
    } else if (r == 'client') {
      return 'Rating Client';
    }
    return 'Rating';
  }

  String _getHintText(String role) {
    final r = role.toLowerCase();
    if (r == 'contractor' || r == 'contractor_vendor' || r == 'kontraktor') {
      return 'Berikan diskripsi dan ulasan tentang kontraktor....';
    } else if (r == 'architect' || r == 'arsitek') {
      return 'Berikan diskripsi dan ulasan tentang arsitek....';
    } else if (r == 'client') {
      return 'Berikan diskripsi dan ulasan tentang client....';
    }
    return 'Berikan diskripsi dan ulasan....';
  }

  bool _checkShowFileUpload(String role) {
    return role.toLowerCase() == 'client';
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FormRatingBloc, FormRatingState>(
      listener: _blocListener,
      builder: (context, state) {
        if (state.status == FormRatingStatus.loading) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            appBar: GlobalAppBar(title: 'Rating', showBackButton: true),
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: const GlobalAppBar(title: 'Rating', showBackButton: true),
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, FormRatingState state) {
    final double padH = context.widthPct(0.05).clamp(16.0, 24.0);
    final double padV = context.heightPct(0.025).clamp(16.0, 24.0);
    final double avatarRadius = context.widthPct(0.07).clamp(24.0, 32.0);
    final double nameSize = context.widthPct(0.045).clamp(15.0, 18.0);

    final ratingLabel = _getRatingLabel(state.role);
    final hintText = _getHintText(state.role);
    final showFileUpload = _checkShowFileUpload(state.reviewerRole);

    final Widget bodyContent = Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: avatarRadius,
                      backgroundColor: AppColors.primaryLightGrey,
                      backgroundImage: state.clientImageUrl != null
                          ? NetworkImage(state.clientImageUrl!)
                          : null,
                      child: state.clientImageUrl == null
                          ? Icon(
                              Icons.person,
                              color: AppColors.textSecondaryDark,
                              size: avatarRadius,
                            )
                          : null,
                    ),
                    SizedBox(width: context.widthPct(0.035).clamp(12.0, 16.0)),
                    Expanded(
                      child: Text(
                        state.clientName.isNotEmpty
                            ? state.clientName
                            : 'Belum ada nama',
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontSize: nameSize,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.heightPct(0.03).clamp(20.0, 28.0)),
                Text(
                  ratingLabel,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: context.heightPct(0.015).clamp(10.0, 14.0)),
                StarRatingWidget(
                  selectedRating: state.selectedRating,
                  onStarTapped: (rating) {
                    context.read<FormRatingBloc>().add(
                          FormRatingStarSelected(rating),
                        );
                  },
                ),
                SizedBox(height: context.heightPct(0.03).clamp(20.0, 28.0)),
                Text(
                  'Deskripsi Tambahan',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: context.heightPct(0.012).clamp(8.0, 12.0)),
                GlobalTextField(
                  controller: _descController,
                  hintText: hintText,
                  maxLines: 5,
                  fillColor: AppColors.primaryLightGrey.withValues(alpha: 0.4),
                  keyboardType: TextInputType.multiline,
                  onChanged: (value) {
                    context.read<FormRatingBloc>().add(
                          FormRatingDescriptionChanged(value),
                        );
                  },
                ),
                if (showFileUpload) ...[
                  SizedBox(height: context.heightPct(0.03).clamp(20.0, 28.0)),
                  FileUploadWidget(
                    label: 'Dokumen Pendukung',
                    fileName: state.fileUrl,
                    fileExtension: 'mixed',
                    onFileChanged: (fileUrl) {
                      context.read<FormRatingBloc>().add(
                            FormRatingFileUrlChanged(fileUrl),
                          );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(padH, 16.0, padH, padV),
            child: SizedBox(
              width: double.infinity,
              child: MainButton(
                text: 'Kirim Rating',
                icon: LucideIcons.send,
                borderRadius: 24,
                padding: const EdgeInsets.symmetric(vertical: 16),
                onPressed: () {
                  context.read<FormRatingBloc>().add(
                        SubmitFormRatingRequested(),
                      );
                },
              ),
            ),
          ),
        ),
      ],
    );

    if (state.status == FormRatingStatus.loading) {
      return AbsorbPointer(child: GlobalSkeleton(child: bodyContent));
    }

    return bodyContent;
  }

  void _blocListener(BuildContext context, FormRatingState state) {
    if (state.status == FormRatingStatus.success) {
      SnackbarUtils.showSuccess('Rating berhasil dikirim!');
      context.pop();
    } else if (state.status == FormRatingStatus.failure) {
      SnackbarUtils.showError(state.errorMessage ?? 'Terjadi kesalahan.');
    }
  }
}