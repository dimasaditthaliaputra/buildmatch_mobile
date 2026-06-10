import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_offer_bloc.dart';
import 'package:buildmatch_mobile/features/architect/presentation/widgets/dashboard/budget_range_input.dart';
import 'package:buildmatch_mobile/features/architect/presentation/widgets/project/estimasi_waktu_picker.dart';
import 'package:buildmatch_mobile/features/architect/presentation/widgets/project/project_info_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/main_button.dart';
import '../../../../core/widgets/global_text_field.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../domain/entities/Architect_project_detail_entity.dart';

class ArchitectProjectOfferPageProvider extends StatelessWidget {
  final ArchitectProjectDetailEntity project;
  const ArchitectProjectOfferPageProvider({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<ArchitectProjectOfferBloc>(),
      child: ArchitectProjectOfferPage(project: project),
    );
  }
}

class ArchitectProjectOfferPage extends StatelessWidget {
  final ArchitectProjectDetailEntity project;
  const ArchitectProjectOfferPage({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return ArchitectProjectOfferView(project: project);
  }
}

class ArchitectProjectOfferView extends StatefulWidget {
  final ArchitectProjectDetailEntity project;
  const ArchitectProjectOfferView({super.key, required this.project});

  @override
  State<ArchitectProjectOfferView> createState() =>
      _ArchitectProjectOfferViewState();
}

class _ArchitectProjectOfferViewState
    extends State<ArchitectProjectOfferView> {
  final _pesanController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _pesanController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSubmit(BuildContext context, ArchitectProjectOfferState state) {
    if (!state.isFormValid) {
      SnackbarUtils.showError('Lengkapi semua data penawaran (Pesan min. 10 karakter)');
      return;
    }

    context.read<ArchitectProjectOfferBloc>().add(
      PenawaranSubmitted(projectId: widget.project.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Ajukan Penawaran',
        backgroundColor: AppColors.surface,
        titleColor: AppColors.primary,
        titleFontSize: 20,
        titleFontWeight: FontWeight.w700,
        showBackButton: true,
        centerTitle: false,
      ),
      body: BlocConsumer<ArchitectProjectOfferBloc, ArchitectProjectOfferState>(
        listenWhen: (previous, current) =>
            previous.submitStatus != current.submitStatus,
        listener: (context, state) {
          if (state.submitStatus == ProjectOfferSubmitStatus.success) {
            SnackbarUtils.showSuccess('Penawaran berhasil diajukan!');
            Future.delayed(const Duration(milliseconds: 800), () {
              if (context.mounted) context.pop();
            });
          } else if (state.submitStatus == ProjectOfferSubmitStatus.failure) {
            SnackbarUtils.showError(state.errorMessage ?? 'Terjadi kesalahan');
          }
        },
        builder: (context, state) {
          final isLoading = state.isLoading;

          return Stack(
            children: [
              SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.only(bottom: 160),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(32),
                              bottomRight: Radius.circular(32),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                          child: ProjectInfoCard(
                            namaProyek: widget.project.title,
                            // RentPriceMin is formatted as string in entity but card takes double? Let's check budgetMin or rentPriceMin
                            budgetMin: _parseBudgetToDouble(widget.project.budgetMin),
                            budgetMax: _parseBudgetToDouble(widget.project.budgetMax),
                            batasWaktu: DateTime.tryParse(widget.project.endDate) ?? DateTime.now().add(const Duration(days: 30)),
                            deskripsi: widget.project.description,
                            isAktif: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BudgetRangeInput(
                            title: 'Pilih Rentang Budget',
                            onMinChanged: (value) => context
                                .read<ArchitectProjectOfferBloc>()
                                .add(BudgetMinChanged(value)),
                            onMaxChanged: (value) => context
                                .read<ArchitectProjectOfferBloc>()
                                .add(BudgetMaxChanged(value)),
                          ),
                          const SizedBox(height: 24),

                          Text(
                            'Pesan Untuk Klien',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),

                          GlobalCard(
                            width: context.screenWidth,
                            margin: EdgeInsets.zero,
                            padding: EdgeInsets.zero,
                            backgroundColor: AppColors.primaryLightGrey,
                            borderRadius: 12.0,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            child: GlobalTextField(
                              controller: _pesanController,
                              hintText:
                                  'Jelaskan mengapa Anda kandidat terbaik...',
                              maxLines: 5,
                              fillColor: AppColors.primaryLightGrey,
                              hintStyle: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                              onChanged: (value) {
                                context.read<ArchitectProjectOfferBloc>().add(
                                  PesanChanged(value),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 24),

                          EstimasiWaktuPicker(
                            selectedDate: state.estimasiWaktu,
                            onDateSelected: (date) {
                              if (date != null) {
                                context.read<ArchitectProjectOfferBloc>().add(
                                  EstimasiWaktuChanged(date),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.9),
                        blurRadius: 20,
                        spreadRadius: 10,
                        offset: const Offset(0, -10),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: isLoading
                          ? GlobalSkeleton(
                              child: const MainButton(
                                text: 'Kirim Penawaran',
                                icon: Icons.send_rounded,
                                backgroundColor: AppColors.primary, 
                                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                                onPressed: null,
                              ),
                            )
                          : MainButton(
                              text: 'Kirim Penawaran',
                              icon: Icons.send_rounded,
                              backgroundColor: state.isFormValid
                                  ? AppColors.primary
                                  : AppColors.primary.withOpacity(0.4),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                              onPressed: () => _onSubmit(context, state),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  double _parseBudgetToDouble(String budgetStr) {
    if (budgetStr.isEmpty || budgetStr == '-') return 0.0;
    
    String cleanStr = budgetStr.replaceAll('Rp', '').replaceAll(' ', '').toLowerCase();
    
    if (cleanStr.contains('m')) {
      cleanStr = cleanStr.replaceAll('m', '');
      double? val = double.tryParse(cleanStr);
      if (val != null) return val * 1000000000;
    } else if (cleanStr.contains('jt')) {
      cleanStr = cleanStr.replaceAll('jt', '');
      double? val = double.tryParse(cleanStr);
      if (val != null) return val * 1000000;
    }
    
    return double.tryParse(cleanStr) ?? 0.0;
  }
}
