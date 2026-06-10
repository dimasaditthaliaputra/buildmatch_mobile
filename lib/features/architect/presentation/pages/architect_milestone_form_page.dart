import 'package:buildmatch_mobile/features/architect/presentation/widgets/project/architect_manual_milestone_card.dart';
import 'package:buildmatch_mobile/features/architect/presentation/widgets/project/architect_milestone_empty_state.dart';
import 'package:buildmatch_mobile/features/architect/presentation/widgets/project/architect_system_milestone_card.dart';
import 'package:buildmatch_mobile/features/architect/presentation/widgets/project/architect_tambah_milestone_button.dart';
import 'package:buildmatch_mobile/features/architect/presentation/widgets/project/total_alokasi_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../config/injection_container.dart';
import '../../../../core/widgets/filter_bar_widget.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/main_button.dart';
import '../../../../core/utils/idr_formatter.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../domain/entities/architect_milestone_entity.dart';
import '../../domain/usecases/get_architect_system_milestones_usecase.dart';
import '../../domain/usecases/get_architect_publikasi_milestone_usecase.dart';
import '../bloc/architect_milestone_bloc.dart';
import '../bloc/architect_milestone_event.dart';
import '../bloc/architect_milestone_state.dart';

class ArchitectMilestoneFormPage extends StatelessWidget {
  final String projectId;
  final double totalNilaiKontrak;

  const ArchitectMilestoneFormPage({
    super.key,
    required this.projectId,
    required this.totalNilaiKontrak,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ArchitectMilestoneBloc(
        getSystemMilestones: sl<ArchitectGetSystemMilestonesUseCase>(),
        publikasiMilestone: sl<ArchitectPublikasiMilestoneUseCase>(),
        totalNilaiKontrak: totalNilaiKontrak,
        projectId: projectId,
      ),
      child: const _ArchitectMilestoneFormView(),
    );
  }
}

class _ArchitectMilestoneFormView extends StatefulWidget {
  const _ArchitectMilestoneFormView();

  @override
  State<_ArchitectMilestoneFormView> createState() =>
      _ArchitectMilestoneFormViewState();
}

class _ArchitectMilestoneFormViewState
    extends State<_ArchitectMilestoneFormView> {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ArchitectMilestoneBloc, ArchitectMilestoneState>(
      listener: (context, state) {
        if (state is ArchitectMilestonePublishSuccess) {
          SnackbarUtils.showSuccess('Milestone berhasil dipublikasikan!');
          Navigator.of(context).pop(true);
        }
        if (state is ArchitectMilestoneError) {
          SnackbarUtils.showError(state.message);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: const GlobalAppBar(
            showBackButton: true,
            title: 'Buat Milestone Project',
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(child: _buildBody(context, state)),
                _PublikasiButton(state: state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ArchitectMilestoneState state) {
    // Menampilkan efek skeleton saat state sedang loading atau initial
    if (state is ArchitectMilestoneLoading ||
        state is ArchitectMilestoneInitial) {
      return _buildSkeleton(context);
    }
    if (state is ArchitectMilestoneLoaded) {
      return _ArchitectMilestoneContent(state: state);
    }
    return const SizedBox.shrink();
  }

  // --- Fungsi Render Skeleton ---
  Widget _buildSkeleton(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Skeleton untuk FilterBar (Dari Sistem / Input Manual)
          GlobalSkeleton.card(
            width: double.infinity,
            height: 48,
            borderRadius: 24,
          ),
          const SizedBox(height: 16),

          // Skeleton untuk TotalAlokasiWidget
          GlobalSkeleton.card(
            width: double.infinity,
            height: 110,
            borderRadius: 12,
          ),
          const SizedBox(height: 12),

          // Skeleton untuk Sisa Dana Box
          GlobalSkeleton.card(
            width: double.infinity,
            height: 60,
            borderRadius: 8,
          ),
          const SizedBox(height: 16),

          // Skeleton untuk List Card Milestone (Menampilkan 3 dummy card)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            itemBuilder: (_, i) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: GlobalSkeleton.card(
                  width: double.infinity,
                  height: 160, // Perkiraan tinggi satu card milestone
                  borderRadius: 12,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ArchitectMilestoneContent extends StatelessWidget {
  final ArchitectMilestoneLoaded state;

  const _ArchitectMilestoneContent({required this.state});

  @override
  Widget build(BuildContext context) {
    if (!state.isTotalNilaiSaved) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(children: [_TotalDanaInputCard()]),
      );
    }

    final bloc = context.read<ArchitectMilestoneBloc>();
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
          // Total Dana Kontrak (Tersimpan) Banner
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
                bloc.add(ArchitectMilestoneInputModeChanged(mode)),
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
            const ArchitectMilestoneEmptyState()
          else if (isManual)
            _ManualList(state: state)
          else
            _SystemList(state: state),

          const SizedBox(height: 16),

          if (isManual)
            ArchitectTambahMilestoneButton(
              isEnabled: !isFull,
              onTap: () {
                bloc.add(ArchitectMilestoneAdded());
              },
            ),
        ],
      ),
    );
  }
}

class _SystemList extends StatelessWidget {
  final ArchitectMilestoneLoaded state;

  const _SystemList({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ArchitectMilestoneBloc>();

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.milestones.length,
      itemBuilder: (_, i) {
        final m = state.milestones[i];
        final isDisabled = i > 0 && state.milestones[i - 1].deadline == null;
        final previousDeadline = i > 0
            ? state.milestones[i - 1].deadline
            : null;

        return ArchitectSystemMilestoneCard(
          key: ValueKey(m.id),
          milestone: m,
          isDisabled: isDisabled,
          previousDeadline: previousDeadline,
          onDeadlineChanged: (date) => bloc.add(
            ArchitectMilestoneSystemDeadlineUpdated(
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
  final ArchitectMilestoneLoaded state;

  const _ManualList({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ArchitectMilestoneBloc>();

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      onReorder: (oldIdx, newIdx) => bloc.add(
        ArchitectMilestoneReordered(oldIndex: oldIdx, newIndex: newIdx),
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
            ? state.milestones[i - 1].deadline
            : null;

        return ArchitectManualMilestoneCard(
          key: ValueKey(m.id),
          milestone: m,
          index: i,
          totalNilaiKontrak: state.totalNilaiKontrak,
          previousDeadline: previousDeadline,
          onChanged: (updated) => bloc.add(ArchitectMilestoneUpdated(updated)),
          onDelete: () => bloc.add(ArchitectMilestoneDeleted(m.id)),
        );
      },
    );
  }
}

class _PublikasiButton extends StatelessWidget {
  final ArchitectMilestoneState state;

  const _PublikasiButton({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state is! ArchitectMilestoneLoaded ||
        !(state as ArchitectMilestoneLoaded).isTotalNilaiSaved) {
      return const SizedBox.shrink();
    }

    final isLoading = state is ArchitectMilestonePublishing;
    final canPublish =
        state is ArchitectMilestoneLoaded &&
        (state as ArchitectMilestoneLoaded).canPublish;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
      child: SizedBox(
        width: double.infinity,
        child: MainButton(
          text: isLoading ? 'Mempublikasikan...' : 'Publikasi Milestone',
          icon: isLoading ? null : Icons.send,
          onPressed: canPublish && !isLoading
              ? () => context.read<ArchitectMilestoneBloc>().add(
                  const ArchitectMilestonePublished(),
                )
              : null,
          backgroundColor: canPublish && !isLoading
              ? AppColors.primary
              : AppColors.primaryLightGrey,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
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
                      context.read<ArchitectMilestoneBloc>().add(
                        ArchitectMilestoneSaveTotalNilai(_parsedValue),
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
