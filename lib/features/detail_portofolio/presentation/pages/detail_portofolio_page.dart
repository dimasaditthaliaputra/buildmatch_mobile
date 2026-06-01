import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/widgets/global_text_field.dart';
import '../../../../core/widgets/main_button.dart';

import '../../domain/entities/portofolio_entity.dart';
import '../bloc/portofolio_bloc.dart';
import '../widgets/upload_image_widget.dart';

class DetailPortofolioPageProvider extends StatelessWidget {
  final PortofolioEntity? portfolio;
  const DetailPortofolioPageProvider({super.key, this.portfolio});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<PortofolioBloc>()..add(SetFormInitialValues(portfolio)),
      child: DetailPortofolioPage(portfolio: portfolio),
    );
  }
}

class DetailPortofolioPage extends StatefulWidget {
  final PortofolioEntity? portfolio;
  const DetailPortofolioPage({super.key, this.portfolio});

  @override
  State<DetailPortofolioPage> createState() => _DetailPortofolioPageState();
}

class _DetailPortofolioPageState extends State<DetailPortofolioPage> {
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // Prefill data awal jika mengedit
    if (widget.portfolio != null) {
      _judulController.text = widget.portfolio!.judul;
      _deskripsiController.text = widget.portfolio!.deskripsi;
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickImages(BuildContext context) async {
    final results = await _picker.pickMultiImage(imageQuality: 80);
    if (results.isNotEmpty && context.mounted) {
      final paths = results.map((xf) => xf.path).toList();
      context.read<PortofolioBloc>().add(ImagesAdded(paths));
    }
  }

  void _onSubmit(BuildContext context, PortofolioState state) {
    if (!state.isFormValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lengkapi semua data (Deskripsi min. 10 karakter)',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textLight),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }
    context.read<PortofolioBloc>().add(const PortofolioSubmitted());
  }

  void _onDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          'Hapus Portofolio?',
          style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus portofolio ini? Tindakan ini tidak dapat dibatalkan.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'Batal',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondaryDark),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              context.read<PortofolioBloc>().add(const DeletePortofolioRequested());
            },
            child: Text(
              'Hapus',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double horizontalPadding = context.widthPct(0.05);

    return BlocConsumer<PortofolioBloc, PortofolioState>(
      listenWhen: (previous, current) =>
          previous.submitStatus != current.submitStatus ||
          previous.loadStatus != current.loadStatus ||
          previous.deleteStatus != current.deleteStatus,
      listener: (context, state) {
        // Penanganan status pengiriman data
        if (state.submitStatus == PortofolioSubmitStatus.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.portfolio == null 
                    ? 'Portofolio berhasil dipublikasikan!'
                    : 'Portofolio berhasil diperbarui!',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textLight,
                ),
              ),
              backgroundColor: AppColors.success,
            ),
          );
          Future.delayed(const Duration(milliseconds: 800), () {
            if (context.mounted) context.pop(true); // Return true agar list ter-refresh
          });
        } else if (state.submitStatus == PortofolioSubmitStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'Terjadi kesalahan saat mempublikasikan',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textLight,
                ),
              ),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );
        }

        // Penanganan status penghapusan data
        if (state.deleteStatus == PortofolioDeleteStatus.success) {
          _judulController.clear();
          _deskripsiController.clear();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Portofolio berhasil dihapus!',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textLight,
                ),
              ),
              backgroundColor: AppColors.success,
            ),
          );
          Future.delayed(const Duration(milliseconds: 800), () {
            if (context.mounted) context.pop(true); // Return true agar list ter-refresh
          });
        } else if (state.deleteStatus == PortofolioDeleteStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'Gagal menghapus portofolio',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textLight,
                ),
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        final bool isEditing = widget.portfolio != null;
        final bool isArchitect = state.roleName == 'arsitek';
        
        // Menentukan warna branding aktif secara dinamis
        final Color activePrimaryColor = isArchitect 
            ? AppColors.architectPrimary 
            : AppColors.contractorPrimary;

        Widget bodyContent = SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionLabel(label: 'Judul Portofolio'),
              const SizedBox(height: 8),
              GlobalTextField(
                controller: _judulController,
                hintText: isArchitect 
                    ? 'Contoh: Villa Bali Modern Minimalis' 
                    : 'Contoh: Renovasi Ruko Sipil Kebayoran',
                fillColor: AppColors.surface,
                onChanged: (val) =>
                    context.read<PortofolioBloc>().add(JudulChanged(val)),
              ),

              const SizedBox(height: 20),

              _SectionLabel(label: 'Deskripsi Proyek'),
              const SizedBox(height: 8),
              GlobalTextField(
                controller: _deskripsiController,
                hintText: isArchitect
                    ? 'Jelaskan konsep desain arsitektur, tantangan layout, pencahayaan, material fasad yang dipakai...'
                    : 'Jelaskan lingkup konstruksi, struktur bangunan, pengerjaan MEP, tantangan lapangan, dan material fisik...',
                maxLines: 6,
                fillColor: AppColors.primaryLightGrey,
                contentPadding: const EdgeInsets.all(16),
                onChanged: (val) =>
                    context.read<PortofolioBloc>().add(DeskripsiChanged(val)),
              ),

              const SizedBox(height: 20),

              _SectionLabel(label: 'Upload Portofolio Project'),
              const SizedBox(height: 8),

              BlocBuilder<PortofolioBloc, PortofolioState>(
                buildWhen: (prev, curr) => prev.imagePaths != curr.imagePaths,
                builder: (context, state) {
                  return UploadGambarWidget(
                    imagePaths: state.imagePaths,
                    onUploadTap: () => _pickImages(context),
                    onRemove: (index) => context.read<PortofolioBloc>().add(
                      ImageRemoved(index),
                    ),
                  );
                },
              ),

              if (isEditing) ...[
                const SizedBox(height: 32),
                OutlinedButton.icon(
                  onPressed: () => _onDelete(context),
                  icon: const Icon(LucideIcons.trash2, color: AppColors.error, size: 20),
                  label: Text(
                    'Hapus Portofolio',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ],
            ],
          ),
        );

        Widget bottomBarContent = Container(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            12,
            horizontalPadding,
            MediaQuery.of(context).padding.bottom + 12,
          ),
          child: MainButton(
            text: isEditing ? 'Simpan Perubahan' : 'Publikasi Portofolio',
            icon: isEditing ? LucideIcons.save : LucideIcons.sendHorizontal,
            borderRadius: 24,
            backgroundColor: activePrimaryColor, // Set warna aktif berdasarkan role
            padding: const EdgeInsets.symmetric(vertical: 16),
            onPressed: () => _onSubmit(context, state),
          ),
        );

        final bool isPageOrSubmitLoading = state.loadStatus == PortofolioLoadStatus.loading || state.isLoading;

        if (isPageOrSubmitLoading) {
          bodyContent = AbsorbPointer(
            child: GlobalSkeleton(
              child: bodyContent,
            ),
          );
          bottomBarContent = AbsorbPointer(
            child: GlobalSkeleton(
              borderRadius: 24,
              child: bottomBarContent,
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: GlobalAppBar(
            title: isEditing ? 'Edit Portofolio' : 'Detail Portofolio',
            backgroundColor: AppColors.background,
            showBackButton: !state.isLoading,
          ),
          body: bodyContent,
          bottomNavigationBar: bottomBarContent,
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTextStyles.bodyMedium.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}
