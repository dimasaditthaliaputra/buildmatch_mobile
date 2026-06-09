import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../config/injection_container.dart';
import '../../../../core/widgets/filter_bar_widget.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/widgets/main_button.dart';
import '../../../../core/utils/idr_formatter.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../domain/entities/contractor_milestone_entity.dart';
import '../../domain/usecases/contractor_get_system_milestones_usecase.dart';
import '../../domain/usecases/contractor_publikasi_milestone_usecase.dart';
import '../bloc/contractor_milestone_bloc.dart';
import '../bloc/contractor_milestone_event.dart';
import '../bloc/contractor_milestone_state.dart';
import '../widgets/contractor_milestone_empty_state.dart';
import '../widgets/contractor_manual_milestone_card.dart';
import '../widgets/contractor_system_milestone_card.dart';
import '../widgets/contractor_tambah_milestone_button.dart';
import '../widgets/total_alokasi_widget.dart';

class ContractorMilestoneFormPage extends StatelessWidget {
  final double totalNilaiKontrak;
  final String projectId;

  const ContractorMilestoneFormPage({
    super.key,
    required this.totalNilaiKontrak,
    required this.projectId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ContractorMilestoneBloc(
        getSystemMilestones: sl<ContractorGetSystemMilestonesUseCase>(),
        publikasiMilestone: sl<ContractorPublikasiMilestoneUseCase>(),
        totalNilaiKontrak: totalNilaiKontrak,
        projectId: projectId,
      ),
      child: const _ContractorMilestoneFormView(),
    );
  }
}

class _ContractorMilestoneFormView extends StatefulWidget {
  const _ContractorMilestoneFormView();

  @override
  State<_ContractorMilestoneFormView> createState() =>
      _ContractorMilestoneFormViewState();
}

class _ContractorMilestoneFormViewState
    extends State<_ContractorMilestoneFormView> {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ContractorMilestoneBloc, ContractorMilestoneState>(
      listener: (context, state) {
        if (state is ContractorMilestonePublishSuccess) {
          SnackbarUtils.showSuccess('Milestone berhasil dipublikasikan!');
          Navigator.of(context).pop(true);
        }
        if (state is ContractorMilestoneError) {
          SnackbarUtils.showError(state.message);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: GlobalAppBar(
            showBackButton: true,
            title: 'Buat Milestone Project',
          ),
          body: Column(
            children: [
              Expanded(child: _buildBody(context, state)),
              _PublikasiButton(state: state),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ContractorMilestoneState state) {
    if (state is ContractorMilestoneLoading ||
        state is ContractorMilestoneInitial) {
      return const _ContractorMilestoneFormSkeleton();
    }
    if (state is ContractorMilestoneLoaded) {
      return _ContractorMilestoneContent(state: state);
    }
    return const SizedBox.shrink();
  }
}

class _ContractorMilestoneContent extends StatelessWidget {
  final ContractorMilestoneLoaded state;

  const _ContractorMilestoneContent({required this.state});

  @override
  Widget build(BuildContext context) {
    if (!state.isTotalNilaiSaved) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(children: [_TotalDanaInputCard()]),
      );
    }

    final bloc = context.read<ContractorMilestoneBloc>();
    final isManual = state.inputMode == MilestoneInputMode.manual;
    final isFull = state.totalAlokasi >= 1.0;

    final totalTerpakai = state.totalNilaiKontrak * state.totalAlokasi;
    final sisaDana = state.totalNilaiKontrak - totalTerpakai;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryLightGrey),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Dana Kontrak (Tersimpan)',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        IdrFormatter.formatFull(state.totalNilaiKontrak),
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          FilterBarWidget<MilestoneInputMode>(
            tabs: MilestoneInputMode.values,
            activeTab: state.inputMode,
            margin: EdgeInsets.zero,
            labelBuilder: (mode) => mode == MilestoneInputMode.dariSistem
                ? 'Dari Sistem'
                : 'Input Manual',
            onTabChanged: (mode) =>
                bloc.add(ContractorMilestoneInputModeChanged(mode)),
          ),
          const SizedBox(height: 16),

          TotalAlokasiWidget(percentage: state.totalAlokasi),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sisa Dana Keseluruhan:',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  IdrFormatter.formatFull(sisaDana),
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: sisaDana >= 0
                        ? const Color(0xFF387C2B)
                        : AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (state.milestones.isEmpty && isManual)
            const ContractorMilestoneEmptyState()
          else if (isManual)
            _ManualList(state: state)
          else
            _SystemList(state: state),

          const SizedBox(height: 16),

          if (isManual)
            ContractorTambahMilestoneButton(
              isEnabled: !isFull,
              onTap: () {
                bloc.add(ContractorMilestoneAdded());
              },
            ),
        ],
      ),
    );
  }
}

class _SystemList extends StatelessWidget {
  final ContractorMilestoneLoaded state;

  const _SystemList({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ContractorMilestoneBloc>();

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.milestones.length,
      itemBuilder: (_, i) {
        final m = state.milestones[i];
        final isDisabled = i > 0 && state.milestones[i - 1].due_date == null;
        final previousDeadline = i > 0
            ? state.milestones[i - 1].due_date
            : null;

        return ContractorSystemMilestoneCard(
          key: ValueKey(m.id),
          milestone: m,
          isDisabled: isDisabled,
          previousDeadline: previousDeadline,
          onDeadlineChanged: (date) => bloc.add(
            ContractorMilestoneSystemDeadlineUpdated(
              milestoneId: m.id,
              deadline: date,
            ),
          ),
        );
      },
    );
  }
}

class _ManualList extends StatelessWidget {
  final ContractorMilestoneLoaded state;

  const _ManualList({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ContractorMilestoneBloc>();

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      onReorder: (oldIdx, newIdx) => bloc.add(
        ContractorMilestoneReordered(oldIndex: oldIdx, newIndex: newIdx),
      ),
      proxyDecorator: (child, _, animation) => Material(
        color: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black26,
        child: child,
      ),
      itemCount: state.milestones.length,
      itemBuilder: (_, i) {
        final m = state.milestones[i];
        final previousDeadline = i > 0
            ? state.milestones[i - 1].due_date
            : null;

        return ContractorManualMilestoneCard(
          key: ValueKey(m.id),
          milestone: m,
          index: i,
          totalNilaiKontrak: state.totalNilaiKontrak,
          previousDeadline: previousDeadline,
          onChanged: (updated) => bloc.add(ContractorMilestoneUpdated(updated)),
          onDelete: () => bloc.add(ContractorMilestoneDeleted(m.id)),
        );
      },
    );
  }
}

class _PublikasiButton extends StatelessWidget {
  final ContractorMilestoneState state;

  const _PublikasiButton({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state is! ContractorMilestoneLoaded ||
        !(state as ContractorMilestoneLoaded).isTotalNilaiSaved) {
      return const SizedBox.shrink();
    }

    final isLoading = state is ContractorMilestonePublishing;
    final canPublish =
        state is ContractorMilestoneLoaded &&
        (state as ContractorMilestoneLoaded).canPublish;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: SizedBox(
            width: double.infinity,
            child: MainButton(
              text: isLoading ? 'Mempublikasikan...' : 'Publikasi Milestone',
              icon: isLoading ? null : Icons.send,
              onPressed: canPublish && !isLoading
                  ? () => context.read<ContractorMilestoneBloc>().add(
                      const ContractorMilestonePublished(),
                    )
                  : null,
              backgroundColor: canPublish && !isLoading
                  ? AppColors.primary
                  : AppColors.primaryLightGrey,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContractorMilestoneFormSkeleton extends StatelessWidget {
  const _ContractorMilestoneFormSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Bar Skeleton
          const GlobalSkeleton(
            width: double.infinity,
            height: 48,
            borderRadius: 8,
          ),
          const SizedBox(height: 16),

          // Total Alokasi Widget Skeleton
          const GlobalSkeleton(
            width: double.infinity,
            height: 72,
            borderRadius: 8,
          ),
          const SizedBox(height: 12),

          // Sisa Dana Keseluruhan Skeleton
          const GlobalSkeleton(
            width: double.infinity,
            height: 56,
            borderRadius: 8,
          ),
          const SizedBox(height: 16),

          // Cards List Skeleton
          ...List.generate(
            3,
            (index) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryLightGrey),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlobalSkeleton.text(width: 140, height: 18),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const GlobalSkeleton(
                        width: 50,
                        height: 44,
                        borderRadius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GlobalSkeleton.text(width: 100, height: 10),
                            const SizedBox(height: 6),
                            GlobalSkeleton.text(width: 160, height: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      GlobalSkeleton.avatar(size: 16),
                      const SizedBox(width: 8),
                      GlobalSkeleton.text(width: 60, height: 12),
                      const Spacer(),
                      GlobalSkeleton.text(width: 80, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalDanaInputCard extends StatefulWidget {
  const _TotalDanaInputCard();

  @override
  State<_TotalDanaInputCard> createState() => _TotalDanaInputCardState();
}

class _TotalDanaInputCardState extends State<_TotalDanaInputCard> {
  final TextEditingController _controller = TextEditingController();
  double _parsedValue = 0.0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final cleanValue = value.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = double.tryParse(cleanValue) ?? 0.0;

    setState(() {
      _parsedValue = parsed;
    });

    if (cleanValue.isNotEmpty) {
      final formattedValue = NumberFormat.decimalPattern(
        'id_ID',
      ).format(int.parse(cleanValue));
      _controller.value = TextEditingValue(
        text: formattedValue,
        selection: TextSelection.collapsed(offset: formattedValue.length),
      );
    } else {
      _controller.value = const TextEditingValue(text: '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isButtonEnabled = _parsedValue > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryLightGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Dana Proyek',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primaryLightGrey),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                border: InputBorder.none,
                hintText: 'Masukkan total dana proyek',
                prefixText: 'Rp ',
                prefixStyle: TextStyle(fontWeight: FontWeight.w600),
              ),
              onChanged: _onChanged,
            ),
          ),
          const SizedBox(height: 16),
          // Disclaimer banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF9E6), // Light warm yellow/amber
              border: Border.all(color: const Color(0xFFFFE0B2)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Disclaimer: Total dana kontrak hanya dapat diinput satu kali. Setelah disimpan, total dana tidak dapat diubah atau dihapus.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: MainButton(
              text: 'Simpan Dana Proyek',
              onPressed: isButtonEnabled
                  ? () {
                      context.read<ContractorMilestoneBloc>().add(
                        ContractorMilestoneSaveTotalNilai(_parsedValue),
                      );
                    }
                  : null,
              backgroundColor: isButtonEnabled
                  ? AppColors.primary
                  : AppColors.primaryLightGrey,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}
