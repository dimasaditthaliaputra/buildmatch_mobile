import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:open_filex/open_filex.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/attachment_cache_manager.dart';
import '../../../../core/utils/file_helper.dart' as file_helper;
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/main_button.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/custom_progress_bar.dart';
import '../../domain/entities/client_milestone_entity.dart';
import '../../domain/entities/milestone_entity.dart';
import '../../../client/project/domain/entities/client_project_detail_entity.dart';
import '../../../inbox/presentation/widgets/full_screen_attachment_viewer.dart';
import '../bloc/client_milestone_bloc.dart';
import '../bloc/client_milestone_event.dart';
import '../bloc/client_milestone_state.dart';
import 'milestone_proof_page.dart';
import 'milestone_payment_page.dart';

/// Entry point with BlocProvider
class ClientMilestonePageProvider extends StatelessWidget {
  final String projectId;
  final String projectName;
  final String projectLocation;

  const ClientMilestonePageProvider({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectLocation,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<ClientMilestoneBloc>()
            ..add(LoadClientMilestones(projectId: projectId)),
      child: ClientMilestonePage(
        projectId: projectId,
        projectName: projectName,
        projectLocation: projectLocation,
      ),
    );
  }
}

class ClientMilestonePage extends StatefulWidget {
  final String projectId;
  final String projectName;
  final String projectLocation;

  const ClientMilestonePage({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectLocation,
  });

  @override
  State<ClientMilestonePage> createState() => _ClientMilestonePageState();
}

class _ClientMilestonePageState extends State<ClientMilestonePage> {
  RealtimeChannel? _milestoneSubscription;
  bool _hasChanges = false;
  bool _canPopSelf = false;

  void _onChangesMade() {
    if (mounted) {
      setState(() {
        _hasChanges = true;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final supabase = Supabase.instance.client;
    _milestoneSubscription = supabase
        .channel('public:milestones:project_id=${widget.projectId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'milestones',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'project_id',
            value: widget.projectId,
          ),
          callback: (payload) {
            debugPrint(
              'Realtime milestone update received: ${payload.toString()}',
            );
            if (mounted) {
              _onChangesMade();
              context.read<ClientMilestoneBloc>().add(
                LoadClientMilestones(projectId: widget.projectId),
              );
            }
          },
        );
    _milestoneSubscription?.subscribe();
  }

  @override
  void dispose() {
    if (_milestoneSubscription != null) {
      Supabase.instance.client.removeChannel(_milestoneSubscription!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _canPopSelf,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (mounted) {
          setState(() {
            _canPopSelf = true;
          });
          Navigator.of(context).pop(_hasChanges);
        }
      },
      child: BlocConsumer<ClientMilestoneBloc, ClientMilestoneState>(
        listener: (context, state) {
          if (state is ClientMilestoneError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ClientMilestoneLoading ||
              state is ClientMilestoneInitial) {
            return _ClientMilestoneSkeleton(
              projectName: widget.projectName,
              projectLocation: widget.projectLocation,
            );
          }
  
          if (state is ClientMilestoneError) {
            return _ClientMilestoneError(
              projectName: widget.projectName,
              projectLocation: widget.projectLocation,
              message: state.message,
              onRetry: () {
                context.read<ClientMilestoneBloc>().add(
                  LoadClientMilestones(projectId: widget.projectId),
                );
              },
            );
          }
  
          if (state is ClientMilestoneLoaded) {
            return _ClientMilestoneContent(
              milestones: state.milestones,
              projectId: widget.projectId,
              projectDetail: state.projectDetail,
              onChangesMade: _onChangesMade,
              hasChanges: _hasChanges,
            );
          }
  
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SKELETON
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneSkeleton extends StatelessWidget {
  final String projectName;
  final String projectLocation;

  const _ClientMilestoneSkeleton({
    required this.projectName,
    required this.projectLocation,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Progres Proyek',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                color: AppColors.primary,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GlobalSkeleton.text(
                      width: 80,
                      height: 24,
                      borderRadius: 12,
                    ),
                    const SizedBox(height: 12),
                    GlobalSkeleton.text(width: 200, height: 28),
                    const SizedBox(height: 6),
                    GlobalSkeleton.text(width: 140, height: 16),
                  ],
                ),
              ),
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlobalSkeleton.text(width: 160, height: 14),
                        GlobalSkeleton.text(width: 50, height: 28),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GlobalSkeleton(
                      width: double.infinity,
                      height: 8,
                      borderRadius: 4,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: GlobalSkeleton(height: 64, borderRadius: 8),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlobalSkeleton(height: 64, borderRadius: 8),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlobalSkeleton(height: 64, borderRadius: 8),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GlobalSkeleton.text(width: 140, height: 20),
                        GlobalSkeleton.text(width: 100, height: 14),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...List.generate(
                      3,
                      (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: GlobalSkeleton.card(height: 100),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ERROR STATE
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneError extends StatelessWidget {
  final String projectName;
  final String projectLocation;
  final String message;
  final VoidCallback onRetry;

  const _ClientMilestoneError({
    required this.projectName,
    required this.projectLocation,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isNotFound =
        message.toLowerCase().contains('tidak ditemukan') ||
        message.toLowerCase().contains('not found') ||
        message.toLowerCase().contains('null') ||
        message.toLowerCase().contains('empty');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Progres Proyek',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfacePale,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surfaceCream, width: 2),
                  ),
                  child: Icon(
                    isNotFound
                        ? Icons.search_off_outlined
                        : LucideIcons.wifiOff,
                    size: 72,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  isNotFound ? 'Project tidak ditemukan' : 'Gagal Memuat Data',
                  style: AppTextStyles.heading2.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  isNotFound
                      ? 'Project yang Anda cari tidak dapat ditemukan atau tidak memiliki data.'
                      : message,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondaryDark,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                MainButton(
                  text: isNotFound ? 'Kembali' : 'Coba Lagi',
                  onPressed: isNotFound
                      ? () => Navigator.pop(context)
                      : onRetry,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// CONTENT (DATA LOADED)
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneContent extends StatelessWidget {
  final List<ClientMilestoneEntity> milestones;
  final String projectId;
  final ClientProjectDetailEntity projectDetail;
  final VoidCallback? onChangesMade;
  final bool hasChanges;

  const _ClientMilestoneContent({
    required this.milestones,
    required this.projectId,
    required this.projectDetail,
    this.onChangesMade,
    required this.hasChanges,
  });

  @override
  Widget build(BuildContext context) {
    final completed = milestones.where((m) => m.isCompleted).length;
    final total = milestones.length;
    final allFiles = _getAllFiles();

    // Determine active milestone
    int activeIndex = -1;
    ClientMilestoneEntity? activeMilestone;
    if (milestones.isNotEmpty) {
      for (int i = 0; i < milestones.length; i++) {
        final m = milestones[i];
        if (m.isInProgress || m.isUnderReview || m.isRejected) {
          activeMilestone = m;
          activeIndex = i;
          break;
        }
      }
      if (activeMilestone == null) {
        if (milestones.every((m) => m.isCompleted)) {
          activeMilestone = milestones.last;
          activeIndex = milestones.length - 1;
        } else {
          activeMilestone = milestones.first;
          activeIndex = 0;
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlobalAppBar(
        title: 'Progres Proyek',
        showBackButton: true,
        backgroundColor: AppColors.surface,
        onBackPressed: () => context.pop(hasChanges),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: () async {
            context.read<ClientMilestoneBloc>().add(
              LoadClientMilestones(projectId: projectId),
            );
            await context.read<ClientMilestoneBloc>().stream.firstWhere(
              (state) =>
                  state is ClientMilestoneLoaded ||
                  state is ClientMilestoneError,
            );
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Stack(
              children: [
                // Header orange block
                Container(
                  height: 180,
                  decoration: const BoxDecoration(color: AppColors.primary),
                ),
                // Scrollable Content Column
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      _buildHeaderInfo(),
                      const SizedBox(height: 16),
                      _buildStatusCard(
                        activeMilestone?.completionPercentage ?? 0.0,
                        completed,
                        total,
                        activeMilestone,
                        activeIndex,
                      ),
                      const SizedBox(height: 20),
                      _buildQuickStats(),
                      const SizedBox(height: 24),
                      _buildStakeholdersHeader(),
                      const SizedBox(height: 12),
                      _buildStakeholdersList(),
                      const SizedBox(height: 24),
                      _buildTimelineHeader(context),
                      const SizedBox(height: 12),
                      _buildTimelinePreview(context),
                      const SizedBox(height: 24),
                      _buildDocumentsHeader(context, allFiles),
                      const SizedBox(height: 12),
                      _buildDocumentsList(context, allFiles),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'PROJEK AKTIF',
            style: AppTextStyles.labelSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              fontSize: 10,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          projectDetail.title,
          style: AppTextStyles.heading1.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              color: Colors.white70,
              size: 16,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                projectDetail.city,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusCard(
    double overallPct,
    int completed,
    int total,
    ClientMilestoneEntity? activeMilestone,
    int activeIndex,
  ) {
    final String phaseText = (activeMilestone != null && activeIndex >= 0)
        ? 'Fase ${activeIndex + 1}: ${activeMilestone.title}'
        : 'Belum ada fase aktif';

    return GlobalCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FASE SAAT INI',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  phaseText,
                  style: AppTextStyles.heading3.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: overallPct,
                          backgroundColor: AppColors.surfaceSoft,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                          minHeight: 6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(overallPct * 100).toStringAsFixed(0)}% Selesai',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Circular indicator
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: CircularProgressIndicator(
                  value: overallPct,
                  strokeWidth: 5,
                  backgroundColor: AppColors.surfaceSoft,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
              Text(
                '${(overallPct * 100).toStringAsFixed(0)}%',
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            title: 'ANGGARAN',
            value: projectDetail.budgetMin,
            isHighlighted: false,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            title: 'UKURAN',
            value: projectDetail.buildingArea.contains('m²')
                ? projectDetail.buildingArea
                : '${projectDetail.buildingArea} m²',
            isHighlighted: false,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            title: 'BATAS WAKTU',
            value: projectDetail.endDate,
            isHighlighted: true,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required bool isHighlighted,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isHighlighted ? const Color(0xFFE5533C) : AppColors.surfaceCream,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: AppTextStyles.labelSmall.copyWith(
              color: isHighlighted ? Colors.white70 : AppColors.textDark,
              fontWeight: FontWeight.w700,
              fontSize: 9,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isHighlighted ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStakeholdersHeader() {
    final hasArchitect =
        projectDetail.architect != null &&
        projectDetail.architect!.id.isNotEmpty &&
        projectDetail.architect!.name != 'Belum Ditentukan';
    final hasContractor =
        projectDetail.contractor != null &&
        projectDetail.contractor!.id.isNotEmpty &&
        projectDetail.contractor!.name != 'Belum Ditentukan';

    if (!hasArchitect && !hasContractor) {
      return const SizedBox.shrink();
    }

    return Text(
      'Stakeholder Proyek',
      style: AppTextStyles.heading3.copyWith(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildStakeholdersList() {
    final hasArchitect =
        projectDetail.architect != null &&
        projectDetail.architect!.id.isNotEmpty &&
        projectDetail.architect!.name != 'Belum Ditentukan';
    final hasContractor =
        projectDetail.contractor != null &&
        projectDetail.contractor!.id.isNotEmpty &&
        projectDetail.contractor!.name != 'Belum Ditentukan';

    if (!hasArchitect && !hasContractor) {
      return const SizedBox.shrink();
    }

    final List<Widget> items = [];

    // Client (PEMILIK) is always present
    items.add(
      _buildStakeholderItem(
        initials: _getInitials(projectDetail.clientName),
        avatarUrl: projectDetail.clientAvatarUrl,
        name: projectDetail.clientName,
        role: 'Klien',
        badgeText: 'PEMILIK',
        badgeBg: const Color(0xFFFFECE9),
        badgeTextClr: const Color(0xFFC84B31),
      ),
    );

    if (hasArchitect) {
      items.add(const Divider(height: 16, color: AppColors.surfaceSoft));
      items.add(
        _buildStakeholderItem(
          initials: _getInitials(projectDetail.architect!.name),
          avatarUrl: projectDetail.architect!.avatarUrl,
          name: projectDetail.architect!.name,
          role: 'Arsitek',
          badgeText: 'DESAIN',
          badgeBg: const Color(0xFFFFF7E6),
          badgeTextClr: const Color(0xFFD48806),
        ),
      );
    }

    if (hasContractor) {
      items.add(const Divider(height: 16, color: AppColors.surfaceSoft));
      items.add(
        _buildStakeholderItem(
          initials: _getInitials(projectDetail.contractor!.name),
          avatarUrl: projectDetail.contractor!.avatarUrl,
          name: projectDetail.contractor!.name,
          role: 'Kontraktor',
          badgeText: 'MEMBANGUN',
          badgeBg: const Color(0xFFE6F7FF),
          badgeTextClr: const Color(0xFF096DD9),
        ),
      );
    }
    return GlobalCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      borderRadius: 12,
      child: Column(children: items),
    );
  }

  Widget _buildStakeholderItem({
    required String initials,
    required String avatarUrl,
    required String name,
    required String role,
    required String badgeText,
    required Color badgeBg,
    required Color badgeTextClr,
  }) {
    final hasValidAvatar = avatarUrl.isNotEmpty && avatarUrl.startsWith('http');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.surfaceCream,
            backgroundImage: hasValidAvatar ? NetworkImage(avatarUrl) : null,
            child: hasValidAvatar
                ? null
                : Text(
                    initials,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          BadgeWidget(
            text: badgeText,
            textColor: badgeTextClr,
            backgroundColor: badgeBg,
            borderColor: Colors.transparent,
            fontSize: 9,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '??';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Widget _buildTimelineHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Projek Timeline',
          style: AppTextStyles.heading3.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (milestones.isNotEmpty)
          GestureDetector(
            onTap: () {
              final hasContractor =
                  projectDetail.contractor != null &&
                  projectDetail.contractor!.id.isNotEmpty &&
                  projectDetail.contractor!.name != 'Belum Ditentukan';
              final professionalName = hasContractor
                  ? projectDetail.contractor!.name
                  : (projectDetail.architect?.name ?? '');
              final professionalAvatar = hasContractor
                  ? projectDetail.contractor!.avatarUrl
                  : (projectDetail.architect?.avatarUrl ?? '');

              context.pushNamed(
                'client-milestone-timeline',
                extra: {
                  'projectId': projectId,
                  'projectName': projectDetail.title,
                  'projectLocation': projectDetail.city,
                  'milestones': milestones,
                  'professionalName': professionalName,
                  'professionalAvatar': professionalAvatar,
                },
              ).then((value) {
                if (value == true && context.mounted) {
                  onChangesMade?.call();
                  context.read<ClientMilestoneBloc>().add(
                    LoadClientMilestones(projectId: projectId),
                  );
                }
              });
            },
            child: Text(
              'Lihat Semua',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTimelinePreview(BuildContext context) {
    if (milestones.isEmpty) {
      return GlobalCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(24),
        borderRadius: 12,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.event_note_outlined,
                size: 48,
                color: AppColors.primaryGrey.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              Text(
                'Belum ada milestone untuk project ini',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final preview = milestones.toList();
    return Column(
      children: List.generate(preview.length, (i) {
        final m = preview[i];
        final isLast = i == preview.length - 1;
        bool isLocked = false;
        for (int j = 0; j < i; j++) {
          if (!preview[j].isCompleted) {
            isLocked = true;
            break;
          }
        }
        return _ClientMilestoneCard(
          milestone: m,
          index: i + 1,
          isLast: isLast,
          projectId: projectId,
          projectLocation: projectDetail.city,
          isLocked: isLocked,
          onApprove: () {
            if (m.isDownPayment) {
              _navigateToPaymentPage(context, m, i + 1);
            } else {
              _navigateToProofPage(context, m);
            }
          },
          onApproveProgress: (progress) {
            _navigateToPaymentPageForProgress(context, m, progress, i + 1);
          },
          onChangesMade: onChangesMade,
        );
      }),
    );
  }

  void _navigateToPaymentPage(
    BuildContext context,
    ClientMilestoneEntity m,
    int phaseNumber,
  ) {
    final hasContractor =
        projectDetail.contractor != null &&
        projectDetail.contractor!.id.isNotEmpty &&
        projectDetail.contractor!.name != 'Belum Ditentukan';
    final professionalName = hasContractor
        ? projectDetail.contractor!.name
        : (projectDetail.architect?.name ?? '');
    final professionalAvatar = hasContractor
        ? projectDetail.contractor!.avatarUrl
        : (projectDetail.architect?.avatarUrl ?? '');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MilestonePaymentPage(
          milestone: m,
          projectName: projectDetail.title,
          professionalName: professionalName,
          professionalAvatar: professionalAvatar,
          phaseNumber: phaseNumber,
        ),
      ),
    ).then((value) {
      if (value == true) {
        onChangesMade?.call();
        context.read<ClientMilestoneBloc>().add(
          LoadClientMilestones(projectId: projectId),
        );
      }
    });
  }

  void _navigateToPaymentPageForProgress(
    BuildContext context,
    ClientMilestoneEntity m,
    dynamic p,
    int phaseNumber,
  ) {
    final hasContractor =
        projectDetail.contractor != null &&
        projectDetail.contractor!.id.isNotEmpty &&
        projectDetail.contractor!.name != 'Belum Ditentukan';
    final professionalName = hasContractor
        ? projectDetail.contractor!.name
        : (projectDetail.architect?.name ?? '');
    final professionalAvatar = hasContractor
        ? projectDetail.contractor!.avatarUrl
        : (projectDetail.architect?.avatarUrl ?? '');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MilestonePaymentPage(
          milestone: m,
          progress: p,
          projectName: projectDetail.title,
          professionalName: professionalName,
          professionalAvatar: professionalAvatar,
          phaseNumber: phaseNumber,
        ),
      ),
    ).then((value) {
      if (value == true) {
        onChangesMade?.call();
        context.read<ClientMilestoneBloc>().add(
          LoadClientMilestones(projectId: projectId),
        );
      }
    });
  }

  void _navigateToProofPage(BuildContext context, ClientMilestoneEntity m) {
    final milestoneEntity = MilestoneEntity(
      id: m.id,
      title: m.title,
      description: m.description,
      status: m.isCompleted
          ? 'SELESAI'
          : (m.isPending ? 'BELUM MULAI' : 'MENUNGGU'),
      isConstruction: false,
      paymentAmount: m.amountDue.toInt(),
      paymentStatus: m.isCompleted ? 'LUNAS' : 'MENUNGGU',
      evidencePhotos: m.attachmentUrls,
      completionPercentage: m.isCompleted ? 1.0 : 0.75,
      reportNote: m.reportNotes ?? '',
      isDownPayment: m.isDownPayment,
    );

    final List<String> photos = [];
    final List<PlatformFile> docs = [];

    for (final url in m.attachmentUrls) {
      final lower = url.toLowerCase();
      if (lower.endsWith('.png') ||
          lower.endsWith('.jpg') ||
          lower.endsWith('.jpeg') ||
          lower.endsWith('.gif')) {
        photos.add(url);
      } else {
        final uri = Uri.tryParse(url);
        final name = (uri != null && uri.pathSegments.isNotEmpty)
            ? uri.pathSegments.last
            : url.split('/').last;
        final decodedName = Uri.decodeComponent(name);
        docs.add(PlatformFile(name: decodedName, size: 0, path: url));
      }
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MilestoneProofPage(
          milestone: milestoneEntity,
          projectLocation: projectDetail.city,
          initialLocalPhotos: photos,
          initialPhotoLocations: const {},
          initialReportNote: m.reportNotes ?? '',
          initialUploadedFiles: docs,
          isReadOnly: true,
          isDownPayment: m.isDownPayment,
          uploadDate: m.updatedAt,
          onSave:
              (
                photos,
                locations,
                reportNote,
                files,
                completionPercentage,
              ) async {
                final phaseNumber =
                    milestones.indexWhere((element) => element.id == m.id) + 1;
                _navigateToPaymentPage(context, m, phaseNumber);
              },
          onReject: (reason) async {
            try {
              final supabase = Supabase.instance.client;
              await supabase
                  .from('milestones')
                  .update({
                    'status': 'rejected',
                    'revision_description': reason,
                  })
                  .eq('id', m.id);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Milestone berhasil ditolak'),
                    backgroundColor: AppColors.success,
                  ),
                );
                context.read<ClientMilestoneBloc>().add(
                  LoadClientMilestones(projectId: projectId),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal menolak milestone: $e'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            }
          },
        ),
      ),
    ).then((value) {
      if (value == true) {
        onChangesMade?.call();
        if (context.mounted) {
          context.read<ClientMilestoneBloc>().add(
            LoadClientMilestones(projectId: projectId),
          );
        }
      }
    });
  }

  List<ClientProjectFile> _getAllFiles() {
    final List<ClientProjectFile> allFiles = [];
    allFiles.addAll(projectDetail.files);

    for (final m in milestones) {
      for (final url in m.attachmentUrls) {
        if (url.isNotEmpty && url.startsWith('http')) {
          final uri = Uri.tryParse(url);
          final name = (uri != null && uri.pathSegments.isNotEmpty)
              ? uri.pathSegments.last
              : url.split('/').last;
          final decodedName = Uri.decodeComponent(name);
          final extParts = decodedName.split('.');
          final type = extParts.length > 1
              ? extParts.last.toUpperCase()
              : 'JPG';
          allFiles.add(
            ClientProjectFile(
              name: decodedName,
              type: type,
              size: 'Bukti Foto',
              url: url,
            ),
          );
        }
      }
    }
    return allFiles;
  }

  Widget _buildDocumentsHeader(
    BuildContext context,
    List<ClientProjectFile> allFiles,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Dokumen Pendukung',
          style: AppTextStyles.heading3.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (allFiles.isNotEmpty)
          GestureDetector(
            onTap: () => _downloadAllFiles(context, allFiles),
            child: Text(
              'Unduh Semua',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDocumentsList(
    BuildContext context,
    List<ClientProjectFile> allFiles,
  ) {
    if (allFiles.isEmpty) {
      return GlobalCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(16),
        borderRadius: 12,
        child: Center(
          child: Text(
            'Belum ada dokumen',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondaryDark,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    return Column(
      children: allFiles.map((file) {
        final isPdf = file.type.toLowerCase() == 'pdf';
        final iconColor = isPdf
            ? const Color(0xFF1890FF)
            : const Color(0xFF52C41A);
        final bgColor = isPdf
            ? const Color(0xFFE6F7FF)
            : const Color(0xFFF6FFED);

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            onTap: () => _previewFile(context, file),
            child: GlobalCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              borderRadius: 10,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isPdf ? LucideIcons.fileText : LucideIcons.file,
                      color: iconColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${file.type} • ${file.size}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      LucideIcons.download,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    onPressed: () => _downloadFile(context, file),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String? _getStoragePath(String url) {
    final keyword = 'storage_public/';
    final index = url.indexOf(keyword);
    if (index != -index) {
      if (index != -1) {
        return url.substring(index + keyword.length);
      }
    }
    return null;
  }

  Future<Uint8List> _downloadBytes(String url, String type) async {
    final cached = await AttachmentCacheManager.getCachedFile(url, type);
    if (cached != null) {
      return await cached.readAsBytes();
    }

    Uint8List bytes;
    final path = _getStoragePath(url);
    if (path != null) {
      try {
        final fetched = await Supabase.instance.client.storage
            .from('storage_public')
            .download(path);
        bytes = fetched;
      } catch (_) {
        final response = await http.get(Uri.parse(url));
        if (response.statusCode != 200) {
          throw Exception('Gagal mengunduh data berkas');
        }
        bytes = response.bodyBytes;
      }
    } else {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Gagal mengunduh data berkas');
      }
      bytes = response.bodyBytes;
    }

    AttachmentCacheManager.saveToCache(url, type, bytes).catchError((e) {
      debugPrint('Background caching failed: $e');
      return File('');
    });

    return bytes;
  }

  void _showLoadingDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _previewFile(BuildContext context, ClientProjectFile file) async {
    final url = file.url;
    final name = file.name;
    final type = file.type.toLowerCase();

    if (url.isEmpty) {
      _showError(context, 'Tautan berkas tidak valid.');
      return;
    }

    _showLoadingDialog(context, 'Mempersiapkan pratinjau...');

    try {
      if (!kIsWeb) {
        final cachedFile = await AttachmentCacheManager.getCachedFile(
          url,
          type,
        );
        if (cachedFile != null) {
          final result = await OpenFilex.open(cachedFile.path);
          if (result.type == ResultType.done) {
            if (!context.mounted) return;
            Navigator.of(context).pop(); // Dismiss loading
            return;
          }
        }
      }

      final bytes = await _downloadBytes(url, type);

      final lowercaseName = name.toLowerCase();
      final isImage =
          lowercaseName.endsWith('.jpg') ||
          lowercaseName.endsWith('.jpeg') ||
          lowercaseName.endsWith('.png') ||
          lowercaseName.endsWith('.webp') ||
          lowercaseName.endsWith('.gif') ||
          lowercaseName.endsWith('.heic') ||
          lowercaseName.endsWith('.heif');
      final isVideo =
          lowercaseName.endsWith('.mp4') ||
          lowercaseName.endsWith('.mov') ||
          lowercaseName.endsWith('.avi') ||
          lowercaseName.endsWith('.mkv') ||
          lowercaseName.endsWith('.3gp') ||
          lowercaseName.endsWith('.webm');
      final isPdf = lowercaseName.endsWith('.pdf');
      final isTxt = lowercaseName.endsWith('.txt');

      if (!context.mounted) return;
      Navigator.of(context).pop(); // Dismiss loading

      if (isImage) {
        if (kIsWeb) {
          final blobUrl = await file_helper.createBlobUrlWeb(bytes);
          if (!context.mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FullScreenAttachmentViewer(
                url: blobUrl,
                title: name,
                type: 'image',
              ),
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FullScreenAttachmentViewer(
                url: url,
                title: name,
                type: 'image',
                bytes: bytes,
              ),
            ),
          );
        }
        return;
      }

      if (isVideo) {
        String playUrl = url;
        if (!kIsWeb) {
          final cachedFile = await AttachmentCacheManager.getCachedFile(
            url,
            type,
          );
          if (cachedFile != null) {
            playUrl = cachedFile.path;
          }
        }
        if (!context.mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FullScreenAttachmentViewer(
              url: playUrl,
              title: name,
              type: 'video',
            ),
          ),
        );
        return;
      }

      if (isTxt) {
        final text = utf8.decode(bytes, allowMalformed: true);
        _showTextPreviewDialog(context, name, text);
        return;
      }

      if (isPdf) {
        if (kIsWeb) {
          final viewId = 'pdf_preview_${DateTime.now().millisecondsSinceEpoch}';
          await file_helper.previewBlobWeb(bytes, name, viewId);
          if (!context.mounted) return;
          _showWebPdfPreviewDialog(context, name, viewId);
        } else {
          String viewUrl = url;
          final path = _getStoragePath(url);
          if (path != null) {
            try {
              final signedResponse = await Supabase.instance.client.storage
                  .from('storage_public')
                  .createSignedUrl(path, 60);
              viewUrl = signedResponse;
            } catch (_) {}
          }
          if (!context.mounted) return;
          _showNativePdfPreviewDialog(context, name, viewUrl);
        }
        return;
      }

      if (!kIsWeb) {
        final cachedFile = await AttachmentCacheManager.getCachedFile(
          url,
          type,
        );
        if (cachedFile != null) {
          final result = await OpenFilex.open(cachedFile.path);
          if (result.type == ResultType.done) {
            return;
          }
        }
      }

      if (!context.mounted) return;
      _showError(
        context,
        'Format file ini tidak mendukung pratinjau langsung. Silakan unduh file untuk melihat isinya.',
      );
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }
      if (!context.mounted) return;
      debugPrint('Gagal memuat pratinjau file: $e');
      _showError(context, 'Gagal memuat pratinjau file');
    }
  }

  void _downloadFile(BuildContext context, ClientProjectFile file) async {
    final url = file.url;
    final name = file.name;
    final type = file.type.toLowerCase();

    if (url.isEmpty) {
      _showError(context, 'Tautan berkas tidak valid.');
      return;
    }

    _showLoadingDialog(context, 'Mengunduh file...');

    try {
      final bytes = await _downloadBytes(url, type);

      final uri = Uri.parse(url);
      final filename = uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : name;

      final path = await file_helper.downloadBlob(bytes, filename);

      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }

      if (path.isEmpty) {
        SnackbarUtils.showInfo('Unduhan dibatalkan');
        return;
      }

      if (kIsWeb) {
        SnackbarUtils.showSuccess('File berhasil diunduh ke folder Downloads.');
      } else {
        SnackbarUtils.showSuccess('File berhasil disimpan!');
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }
      if (!context.mounted) return;
      debugPrint('Gagal mengunduh file: $e');
      _showError(context, 'Gagal mengunduh file');
    }
  }

  void _downloadAllFiles(
    BuildContext context,
    List<ClientProjectFile> files,
  ) async {
    final validFiles = files.where((f) => f.url.isNotEmpty).toList();
    if (validFiles.isEmpty) {
      _showError(context, 'Tidak ada berkas valid untuk diunduh.');
      return;
    }

    _showLoadingDialog(context, 'Mengunduh semua berkas...');

    int successCount = 0;
    int failCount = 0;

    for (final file in validFiles) {
      try {
        final bytes = await _downloadBytes(file.url, file.type.toLowerCase());
        final uri = Uri.parse(file.url);
        final filename = uri.pathSegments.isNotEmpty
            ? uri.pathSegments.last
            : file.name;
        final path = await file_helper.downloadBlob(bytes, filename);
        if (path.isNotEmpty) {
          successCount++;
        } else {
          failCount++;
        }
      } catch (e) {
        debugPrint('Gagal mengunduh berkas ${file.name}: $e');
        failCount++;
      }
    }

    if (context.mounted) {
      Navigator.of(context).pop(); // Dismiss loading
    }

    if (successCount == validFiles.length) {
      SnackbarUtils.showSuccess(
        'Berhasil mengunduh semua berkas ($successCount berkas).',
      );
    } else if (successCount > 0) {
      SnackbarUtils.showInfo(
        '$successCount berkas berhasil diunduh, $failCount berkas gagal.',
      );
    } else {
      if (!context.mounted) return;
      _showError(context, 'Gagal mengunduh semua berkas.');
    }
  }

  void _showTextPreviewDialog(
    BuildContext context,
    String filename,
    String text,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(
              LucideIcons.fileText,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCream,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
            ),
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Tutup',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWebPdfPreviewDialog(
    BuildContext context,
    String filename,
    String viewId,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(
              Icons.picture_as_pdf_outlined,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          height: MediaQuery.of(context).size.height * 0.7,
          child: HtmlElementView(viewType: viewId),
        ),
      ),
    );
  }

  void _showNativePdfPreviewDialog(
    BuildContext context,
    String filename,
    String signedUrl,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(
              Icons.picture_as_pdf_outlined,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceCream,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pratinjau Dokumen PDF Terbuka',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Silakan ketuk tombol di bawah untuk membaca dokumen ini menggunakan penampil in-app perangkat Anda.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryDark,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Batal',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final uri = Uri.parse(signedUrl);
                await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
              } catch (e) {
                debugPrint('Gagal membuka penampil in-app: $e');
                if (!context.mounted) return;
                _showError(context, 'Gagal membuka penampil in-app');
              }
            },
            child: Text(
              'Buka Dokumen',
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    SnackbarUtils.showError(message);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SINGLE MILESTONE CARD
// ─────────────────────────────────────────────────────────────────────────────

class _ClientMilestoneCard extends StatelessWidget {
  final ClientMilestoneEntity milestone;
  final int index;
  final bool isLast;
  final bool isLocked;
  final String projectId;
  final String projectLocation;
  final VoidCallback? onApprove;
  final Function(dynamic)? onApproveProgress;
  final VoidCallback? onChangesMade;

  const _ClientMilestoneCard({
    required this.milestone,
    required this.index,
    required this.isLast,
    required this.projectId,
    required this.projectLocation,
    this.isLocked = false,
    this.onApprove,
    this.onApproveProgress,
    this.onChangesMade,
  });

  @override
  Widget build(BuildContext context) {
    final bool isCompleted = isLocked ? false : milestone.isCompleted;
    final bool isActive = isLocked
        ? false
        : (milestone.isInProgress ||
              milestone.isUnderReview ||
              milestone.isRejected);

    Widget icon = const SizedBox.shrink();
    if (isCompleted) {
      icon = const Icon(Icons.check, color: Colors.white, size: 12);
    } else if (isActive) {
      icon = Center(
        child: Text(
          '$index',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else {
      icon = Center(
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.primaryGrey,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    final Color badgeText;
    final Color badgeBg;
    final String label;

    if (isLocked) {
      badgeText = AppColors.textLight;
      badgeBg = AppColors.primaryUltraGrey;
      label = 'PENDING';
    } else if (milestone.isCompleted) {
      badgeText = AppColors.success;
      badgeBg = AppColors.successBackground;
      label = 'SELESAI';
    } else if (milestone.isInProgress) {
      badgeText = AppColors.textOrangeSecondary;
      badgeBg = AppColors.surfaceCream;
      label = 'AKTIF';
    } else if (milestone.isUnderReview) {
      badgeText = Colors.blue;
      badgeBg = Colors.blue.withValues(alpha: 0.1);
      label = 'DITINJAU';
    } else if (milestone.isRejected) {
      badgeText = AppColors.error;
      badgeBg = AppColors.error.withValues(alpha: 0.1);
      label = 'DITOLAK';
    } else {
      badgeText = AppColors.textLight;
      badgeBg = AppColors.primaryUltraGrey;
      label = 'PENDING';
    }

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 14,
            top: 36,
            bottom: 0,
            child: Container(
              width: 3,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppColors.success
                    : AppColors.primaryLightGrey,
              ),
            ),
          ),
        Positioned(
          left: 4,
          top: 12,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isCompleted
                  ? AppColors.success
                  : (isActive ? AppColors.primary : AppColors.surface),
              shape: BoxShape.circle,
              border: Border.all(
                color: isCompleted
                    ? AppColors.success
                    : (isActive ? AppColors.primary : AppColors.primaryGrey),
                width: 2,
              ),
            ),
            child: icon,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 42, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlobalCard(
                width: null,
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(14),
                backgroundColor: (milestone.isPending || isLocked)
                    ? AppColors.primaryLightGrey
                    : AppColors.surface,
                borderRadius: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            milestone.title,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.primaryBlack,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        BadgeWidget(
                          text: label,
                          textColor: badgeText,
                          backgroundColor: badgeBg,
                          borderColor: Colors.transparent,
                          fontSize: 9,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      milestone.description,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textDark,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.calendar,
                          size: 12,
                          color: AppColors.textSecondaryDark,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Target: ${DateFormatter.formatString(milestone.dueDate)}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondaryDark,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    if (milestone.progressList != null &&
                        milestone.progressList!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      CustomProgressBar(
                        percent: milestone.isCompleted
                            ? 1.0
                            : milestone.completionPercentage,
                        height: 5,
                        borderRadius: 8,
                        backgroundColor: AppColors.surfaceSoft,
                        progressColor: milestone.isCompleted
                            ? AppColors.success
                            : AppColors.primary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        milestone.isCompleted
                            ? '100% · Selesai'
                            : '${(milestone.completionPercentage * 100).toStringAsFixed(0)}% · Sedang dikerjakan',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        color: AppColors.primaryLightGrey,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Daftar Progres',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...(() {
                        final parentProgresses = milestone.progressList!
                            .where((p) => p.parentProgressId == null)
                            .toList();
                        return parentProgresses.asMap().entries.map((entry) {
                          final index = entry.key;
                          final progress = entry.value;
                          final previousPercentage = index > 0
                              ? parentProgresses[index - 1].percentage
                              : 0.0;
                          final increment =
                              progress.percentage - previousPercentage;

                          return _buildProgressItem(
                            context,
                            progress,
                            increment.clamp(0.0, 1.0),
                          );
                        }).toList();
                      })(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressItem(
    BuildContext context,
    dynamic progress,
    double incrementPercentage,
  ) {
    final bool isWaitingApproval = progress.paymentStatus == 'MENUNGGU';
    final bool isSelesai = progress.paymentStatus == 'LUNAS';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primaryLightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  progress.title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '${(incrementPercentage * 100).round()}%',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            progress.description,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textDark,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              BadgeWidget(
                text: progress.paymentStatus,
                textColor: isSelesai
                    ? AppColors.success
                    : AppColors.textOrangeSecondary,
                backgroundColor: isSelesai
                    ? AppColors.successBackground
                    : AppColors.surfaceCream,
                borderColor: Colors.transparent,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
              if (progress.percentage > 0)
                GestureDetector(
                  onTap: () {
                    final milestoneFromProgress = MilestoneEntity(
                      id: progress.id,
                      title: progress.title,
                      description: progress.description,
                      status: isSelesai ? 'SELESAI' : 'MENUNGGU',
                      isConstruction: false,
                      paymentAmount: progress.paymentAmount,
                      paymentStatus: progress.paymentStatus,
                      evidencePhotos: progress.evidencePhotos,
                      completionPercentage: progress.percentage,
                      reportNote: progress.reportNote,
                    );

                    final List<String> photos = [];
                    final List<PlatformFile> docs = [];
                    for (final url in progress.evidencePhotos) {
                      final lower = url.toLowerCase();
                      if (lower.endsWith('.png') ||
                          lower.endsWith('.jpg') ||
                          lower.endsWith('.jpeg') ||
                          lower.endsWith('.gif')) {
                        photos.add(url);
                      } else {
                        final uri = Uri.tryParse(url);
                        final name =
                            (uri != null && uri.pathSegments.isNotEmpty)
                            ? uri.pathSegments.last
                            : url.split('/').last;
                        final decodedName = Uri.decodeComponent(name);
                        docs.add(
                          PlatformFile(name: decodedName, size: 0, path: url),
                        );
                      }
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MilestoneProofPage(
                          milestone: milestoneFromProgress,
                          projectLocation: projectLocation,
                          initialLocalPhotos: photos,
                          initialPhotoLocations: const {},
                          initialReportNote: progress.reportNote,
                          initialUploadedFiles: docs,
                          isReadOnly: true,
                          isFromProgress: true,
                          onSave: (photos, locs, note, files, pct) async {
                            if (onApproveProgress != null) {
                              onApproveProgress!(progress);
                            }
                          },
                        ),
                      ),
                    ).then((value) {
                      if (value == true) {
                        onChangesMade?.call();
                        if (context.mounted) {
                          context.read<ClientMilestoneBloc>().add(
                            LoadClientMilestones(projectId: projectId),
                          );
                        }
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isWaitingApproval
                          ? AppColors.primary
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Text(
                      isWaitingApproval ? 'Tinjau dan Setujui' : 'Lihat Bukti',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isWaitingApproval
                            ? Colors.white
                            : AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
