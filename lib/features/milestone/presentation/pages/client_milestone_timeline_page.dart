import 'package:buildmatch_mobile/core/utils/screen_size.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/custom_progress_bar.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/main_button.dart';
import '../../domain/entities/client_milestone_entity.dart';
import '../../domain/entities/milestone_entity.dart';
import '../../domain/entities/progress_entity.dart';
import '../../data/models/client_milestone_model.dart';
import 'milestone_proof_page.dart';
import 'milestone_payment_page.dart';

/// Halaman Timeline lengkap semua milestone klien.
/// Menerima data milestones via GoRouter extra parameter.
class ClientMilestoneTimelinePage extends StatefulWidget {
  final String projectId;
  final String projectName;
  final String projectLocation;
  final List<ClientMilestoneEntity> milestones;
  final String professionalName;
  final String professionalAvatar;

  const ClientMilestoneTimelinePage({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectLocation,
    required this.milestones,
    this.professionalName = '',
    this.professionalAvatar = '',
  });

  @override
  State<ClientMilestoneTimelinePage> createState() =>
      _ClientMilestoneTimelinePageState();
}

class _ClientMilestoneTimelinePageState
    extends State<ClientMilestoneTimelinePage> {
  late List<ClientMilestoneEntity> _milestones;
  bool _isLoading = false;
  RealtimeChannel? _milestonesSubscription;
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
    _milestones = List.from(widget.milestones);
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final supabase = Supabase.instance.client;
    _milestonesSubscription = supabase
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
              _refreshMilestones();
            }
          },
        );
    _milestonesSubscription?.subscribe();
  }

  @override
  void dispose() {
    if (_milestonesSubscription != null) {
      Supabase.instance.client.removeChannel(_milestonesSubscription!);
    }
    super.dispose();
  }

  Future<void> _refreshMilestones() async {
    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('milestones')
          .select('*, milestone_progresses(*)')
          .eq('project_id', widget.projectId)
          .order('due_date', ascending: true);

      final updatedList = (response as List)
          .map((e) => ClientMilestoneModel.fromJson(e))
          .toList();

      if (mounted) {
        setState(() {
          _milestones = updatedList;
        });
      }
    } catch (e) {
      debugPrint('Error refreshing milestones: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui timeline: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _approveMilestone(ClientMilestoneEntity m) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final supabase = Supabase.instance.client;
      await supabase
          .from('milestones')
          .update({'status': 'completed', 'payment_status': 'LUNAS'})
          .eq('id', m.id);

      // Unlock the next milestone
      final projectId = m.projectId;
      final allMilestones = await supabase
          .from('milestones')
          .select('id, status')
          .eq('project_id', projectId)
          .order('due_date', ascending: true);

      int currentIndex = (allMilestones as List).indexWhere(
        (mil) => mil['id'] == m.id,
      );
      if (currentIndex != -1 && currentIndex < allMilestones.length - 1) {
        final nextMilestone = allMilestones[currentIndex + 1];
        final String nextStatus =
            nextMilestone['status']?.toString().toLowerCase() ?? '';

        if (nextStatus == 'pending' ||
            nextStatus == 'belum mulai' ||
            nextStatus == 'not started') {
          await supabase
              .from('milestones')
              .update({'status': 'in_progress'})
              .eq('id', nextMilestone['id']);
        }
      }

      // Check if all milestones are completed to update the project status
      bool allDone = true;
      for (var mil in allMilestones) {
        final mId = mil['id'];
        if (mId == m.id) {
          // Current one is now completed
        } else {
          final status = mil['status']?.toString().toLowerCase() ?? '';
          if (status != 'completed' && status != 'selesai') {
            allDone = false;
          }
        }
      }

      if (allDone) {
        await supabase
            .from('projects')
            .update({'status': 'completed'})
            .eq('id', projectId);
      }

      // Update local state
      setState(() {
        final idx = _milestones.indexWhere((item) => item.id == m.id);
        if (idx != -1) {
          final updated = ClientMilestoneEntity(
            id: m.id,
            projectId: m.projectId,
            parentMilestoneId: m.parentMilestoneId,
            isDownPayment: m.isDownPayment,
            title: m.title,
            description: m.description,
            amountDue: m.amountDue,
            status: 'completed',
            attachmentUrls: m.attachmentUrls,
            reportNotes: m.reportNotes,
            latitude: m.latitude,
            longitude: m.longitude,
            uploadAddress: m.uploadAddress,
            dueDate: m.dueDate,
            createdAt: m.createdAt,
            updatedAt: DateTime.now(),
          );
          _milestones[idx] = updated;
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Milestone berhasil disetujui!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyetujui milestone: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _rejectMilestone(ClientMilestoneEntity m, String reason) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final supabase = Supabase.instance.client;
      await supabase
          .from('milestones')
          .update({'status': 'rejected', 'revision_description': reason})
          .eq('id', m.id);

      await _refreshMilestones();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Milestone berhasil ditolak'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menolak milestone: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _navigateToPaymentPage(ClientMilestoneEntity m, int phaseNumber) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MilestonePaymentPage(
          milestone: m,
          projectName: widget.projectName,
          professionalName: widget.professionalName,
          professionalAvatar: widget.professionalAvatar,
          phaseNumber: phaseNumber,
        ),
      ),
    ).then((value) {
      if (value == true) {
        _onChangesMade();
        _refreshMilestones();
      }
    });
  }

  void _navigateToPaymentPageForProgress(
    ClientMilestoneEntity m,
    ProgressEntity p,
    int phaseNumber,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MilestonePaymentPage(
          milestone: m,
          progress: p,
          projectName: widget.projectName,
          professionalName: widget.professionalName,
          professionalAvatar: widget.professionalAvatar,
          phaseNumber: phaseNumber,
        ),
      ),
    ).then((value) {
      if (value == true) {
        _onChangesMade();
        _refreshMilestones();
      }
    });
  }

  void _navigateToProofPage(ClientMilestoneEntity m) {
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
          projectLocation: widget.projectLocation,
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
                    _milestones.indexWhere((element) => element.id == m.id) + 1;
                _navigateToPaymentPage(m, phaseNumber);
              },
          onReject: (reason) async {
            await _rejectMilestone(m, reason);
            _onChangesMade();
          },
        ),
      ),
    ).then((value) {
      if (value == true) {
        _onChangesMade();
        _refreshMilestones();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final completed = _milestones.where((m) => m.isCompleted).length;
    final total = _milestones.length;

    // Determine active milestone
    int activeIndex = -1;
    ClientMilestoneEntity? activeMilestone;
    if (_milestones.isNotEmpty) {
      for (int i = 0; i < _milestones.length; i++) {
        final m = _milestones[i];
        if (m.isInProgress || m.isUnderReview || m.isRejected) {
          activeMilestone = m;
          activeIndex = i;
          break;
        }
      }
      if (activeMilestone == null) {
        if (_milestones.every((m) => m.isCompleted)) {
          activeMilestone = _milestones.last;
          activeIndex = _milestones.length - 1;
        } else {
          activeMilestone = _milestones.first;
          activeIndex = 0;
        }
      }
    }

    return PopScope(
      canPop: _canPopSelf,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (mounted) {
          setState(() {
            _canPopSelf = true;
          });
          context.pop(_hasChanges);
        }
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlobalAppBar(
        title: 'Semua Timeline',
        showBackButton: true,
        backgroundColor: AppColors.surface,
        onBackPressed: () => context.pop(_hasChanges),
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: _refreshMilestones,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Stack(
                  children: [
                    // Header orange block
                    Container(
                      height: 180,
                      decoration: const BoxDecoration(color: AppColors.primary),
                    ),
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
                          const SizedBox(height: 24),

                          // ── TIMELINE LABEL ──────────────────────────────────────────
                          Text(
                            'Seluruh Fase Proyek',
                            style: AppTextStyles.heading3.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$completed dari $total fase telah selesai',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondaryDark,
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Full timeline list
                          _buildFullTimeline(context),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
          ],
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
          widget.projectName,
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
                widget.projectLocation,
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

  Widget _buildFullTimeline(BuildContext context) {
    return Column(
      children: List.generate(_milestones.length, (i) {
        final m = _milestones[i];
        final isLast = i == _milestones.length - 1;
        final showGradient =
            !isLast &&
            (m.isInProgress || m.isUnderReview) &&
            _milestones[i + 1].isPending;

        bool isLocked = false;
        for (int j = 0; j < i; j++) {
          if (!_milestones[j].isCompleted) {
            isLocked = true;
            break;
          }
        }

        return _TimelineItem(
          milestone: m,
          index: i + 1,
          isLast: isLast,
          isLocked: isLocked,
          showGradientLine: showGradient,
          onApprove: () {
            if (m.isDownPayment) {
              _navigateToPaymentPage(m, i + 1);
            } else {
              _navigateToProofPage(m);
            }
          },
          onReject: null,
          onPay: () => _navigateToPaymentPage(m, i + 1),
          onApproveProgress: (progress) {
            _navigateToPaymentPageForProgress(m, progress, i + 1);
          },
          onChangesMade: () {
            _onChangesMade();
            _refreshMilestones();
          },
        );
      }),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final ClientMilestoneEntity milestone;
  final int index;
  final bool isLast;
  final bool isLocked;
  final bool showGradientLine;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onPay;
  final Function(ProgressEntity)? onApproveProgress;
  final VoidCallback? onChangesMade;

  const _TimelineItem({
    required this.milestone,
    required this.index,
    required this.isLast,
    this.isLocked = false,
    this.showGradientLine = false,
    this.onApprove,
    this.onReject,
    this.onPay,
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

    return Stack(
      children: [
        // Vertical line
        if (!isLast)
          Positioned(
            left: 14,
            top: 36,
            bottom: 0,
            child: Container(width: 3, decoration: _lineDecoration()),
          ),
        // Icon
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
        // Card
        Padding(
          padding: const EdgeInsets.only(left: 42, bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlobalCard(
                width: null,
                margin: EdgeInsets.zero,
                padding: EdgeInsets.zero,
                backgroundColor: (milestone.isPending || isLocked)
                    ? AppColors.primaryLightGrey
                    : AppColors.surface,
                borderRadius: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title + badge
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
                              _buildStatusBadge(),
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
                              return parentProgresses.asMap().entries.map((
                                entry,
                              ) {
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
                          ] else ...[
                            if (milestone.isCompleted ||
                                milestone.isInProgress) ...[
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
                            ],
                          ],
                          // Report notes (only if available)
                          if (milestone.reportNotes != null &&
                              milestone.reportNotes!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.surfacePale,
                                borderRadius: BorderRadius.circular(8),
                                border: const Border(
                                  left: BorderSide(
                                    color: AppColors.primary,
                                    width: 3,
                                  ),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    LucideIcons.clipboardList,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      milestone.reportNotes!,
                                      style: AppTextStyles.caption.copyWith(
                                        color: AppColors.textDark,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          // Attachment files (mockup style)
                          if (milestone.attachmentUrls.isNotEmpty &&
                              (milestone.isUnderReview ||
                                  milestone.isCompleted ||
                                  milestone.isRejected)) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'File',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                    fontSize: context
                                        .widthPct(0.05)
                                        .clamp(12, 14),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...(() {
                              final imageExtensions = [
                                'jpg',
                                'jpeg',
                                'png',
                                'webp',
                                'gif',
                              ];
                              final images = milestone.attachmentUrls.where((
                                url,
                              ) {
                                final ext = url
                                    .split('.')
                                    .last
                                    .split('?')
                                    .first
                                    .toLowerCase();
                                return imageExtensions.contains(ext);
                              }).toList();

                              final documents = milestone.attachmentUrls.where((
                                url,
                              ) {
                                final ext = url
                                    .split('.')
                                    .last
                                    .split('?')
                                    .first
                                    .toLowerCase();
                                return !imageExtensions.contains(ext);
                              }).toList();

                              return [
                                if (images.isNotEmpty) ...[
                                  Text(
                                    'Bukti Pengerjaan (Foto):',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    height: 60,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: images.length,
                                      separatorBuilder: (context, index) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (context, index) {
                                        final url = images[index];
                                        final bool isNetwork =
                                            url.startsWith('http://') ||
                                            url.startsWith('https://');
                                        final String fullUrl = isNetwork
                                            ? url
                                            : Supabase.instance.client.storage
                                                  .from('storage_public')
                                                  .getPublicUrl(url);

                                        return InkWell(
                                          onTap: () {
                                            showDialog(
                                              context: context,
                                              useSafeArea: false,
                                              builder: (BuildContext dialogContext) {
                                                return Dialog.fullscreen(
                                                  backgroundColor: Colors.black,
                                                  child: Stack(
                                                    children: [
                                                      Center(
                                                        child: InteractiveViewer(
                                                          child: Image.network(
                                                            fullUrl,
                                                            fit: BoxFit.contain,
                                                            errorBuilder:
                                                                (
                                                                  context,
                                                                  error,
                                                                  stackTrace,
                                                                ) => const Center(
                                                                  child: Icon(
                                                                    LucideIcons
                                                                        .imageOff,
                                                                    color: Colors
                                                                        .white,
                                                                    size: 48,
                                                                  ),
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                      SafeArea(
                                                        child: Align(
                                                          alignment:
                                                              Alignment.topLeft,
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets.all(
                                                                  8.0,
                                                                ),
                                                            child: IconButton(
                                                              icon: const Icon(
                                                                Icons.close,
                                                                color: Colors
                                                                    .white,
                                                                size: 28,
                                                              ),
                                                              onPressed: () =>
                                                                  Navigator.of(
                                                                    dialogContext,
                                                                  ).pop(),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                            );
                                          },
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            child: Image.network(
                                              fullUrl,
                                              width: 60,
                                              height: 60,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => Container(
                                                    width: 60,
                                                    height: 60,
                                                    color: AppColors
                                                        .primaryLightGrey,
                                                    child: const Icon(
                                                      LucideIcons.imageOff,
                                                      color: AppColors.gray,
                                                      size: 18,
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                if (documents.isNotEmpty) ...[
                                  Text(
                                    'File Pendukung:',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Column(
                                    children: List.generate(documents.length, (
                                      idx,
                                    ) {
                                      final url = documents[idx];
                                      final uri = Uri.tryParse(url);
                                      final name =
                                          (uri != null &&
                                              uri.pathSegments.isNotEmpty)
                                          ? uri.pathSegments.last
                                          : url.split('/').last;
                                      final decodedName = Uri.decodeComponent(
                                        name,
                                      );
                                      final extParts = decodedName.split('.');
                                      final ext = extParts.length > 1
                                          ? extParts.last.toLowerCase()
                                          : '';

                                      String displayName = decodedName;
                                      if (!displayName.startsWith(
                                        'build_match_',
                                      )) {
                                        final underscoreIndex = displayName
                                            .indexOf('_');
                                        if (underscoreIndex != -1 &&
                                            underscoreIndex <
                                                displayName.length - 1) {
                                          displayName = displayName.substring(
                                            underscoreIndex + 1,
                                          );
                                        }
                                      }

                                      final bool isEven = idx % 2 == 0;
                                      final Color rowBgColor = isEven
                                          ? AppColors.background
                                          : Colors.transparent;

                                      IconData fileIcon = LucideIcons.file;
                                      Color fileIconColor = Colors.grey;
                                      if (ext == 'pdf') {
                                        fileIcon = LucideIcons.fileText;
                                        fileIconColor = AppColors.error;
                                      } else if (ext == 'docx' ||
                                          ext == 'doc') {
                                        fileIcon = LucideIcons.fileText;
                                        fileIconColor = Colors.blue;
                                      } else if (ext == 'xlsx' ||
                                          ext == 'xls' ||
                                          ext == 'csv') {
                                        fileIcon = LucideIcons.fileSpreadsheet;
                                        fileIconColor = Colors.green;
                                      } else if (ext == 'zip' ||
                                          ext == 'rar' ||
                                          ext == '7z') {
                                        fileIcon = LucideIcons.archive;
                                        fileIconColor = Colors.amber;
                                      }

                                      String formattedDate =
                                          DateFormatter.formatDate(
                                            milestone.updatedAt.toLocal(),
                                          );

                                      return Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 4,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: rowBgColor,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              fileIcon,
                                              color: fileIconColor,
                                              size: 24,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: GestureDetector(
                                                onTap: () async {
                                                  final Uri fileUri = Uri.parse(
                                                    url,
                                                  );
                                                  if (await canLaunchUrl(
                                                    fileUri,
                                                  )) {
                                                    await launchUrl(
                                                      fileUri,
                                                      mode: LaunchMode
                                                          .externalApplication,
                                                    );
                                                  } else {
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'Tidak dapat membuka file',
                                                          ),
                                                          backgroundColor:
                                                              AppColors.error,
                                                        ),
                                                      );
                                                    }
                                                  }
                                                },
                                                child: Text(
                                                  displayName,
                                                  style: AppTextStyles
                                                      .bodyMedium
                                                      .copyWith(
                                                        color: AppColors
                                                            .primaryBlue,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              formattedDate,
                                              style: AppTextStyles.caption
                                                  .copyWith(
                                                    color: AppColors
                                                        .textSecondaryDark,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                ],
                              ];
                            }()),
                          ],
                          // Due date
                          const SizedBox(height: 10),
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
                        ],
                      ),
                    ),
                    // Payment strip (if has amount)
                    if (milestone.amountDue > 0) _buildPaymentStrip(),
                  ],
                ),
              ),
              if (milestone.isUnderReview && !milestone.isConstruction) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7E6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFD591)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            LucideIcons.info,
                            color: Color(0xFFD48806),
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            milestone.isDownPayment
                                ? 'Pembayaran Uang Muka'
                                : 'Persetujuan Milestone',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFD48806),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        milestone.isDownPayment
                            ? 'Mitra telah mengajukan tagihan Uang Muka (DP). Silakan lakukan pembayaran untuk memulai proyek.'
                            : 'Mitra telah mengirimkan bukti penyelesaian milestone ini. Harap tinjau laporan dan foto bukti sebelum menyetujui.',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textDark,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (milestone.isDownPayment)
                        MainButton(
                          text: 'Bayar Sekarang',
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          onPressed: onPay,
                        ),
                    ],
                  ),
                ),
              ],
              if ((milestone.isCompleted ||
                      milestone.isUnderReview ||
                      milestone.isRejected) &&
                  !milestone.isConstruction &&
                  !milestone.isDownPayment) ...[
                const SizedBox(height: 8),
                MainButton(
                  text: 'Lihat Bukti',
                  fontSize: 12,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  backgroundColor: AppColors.surfaceCream,
                  textColor: AppColors.primary,
                  onPressed: onApprove,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentStrip() {
    final bool isPaid =
        milestone.isCompleted ||
        milestone.paymentStatus.toUpperCase() == 'LUNAS';

    // Calculate progress payment values dynamically for construction milestones
    int totalPaid = 0;
    final int totalAmount = milestone.amountDue.toInt();

    if (milestone.isConstruction && milestone.progressList != null) {
      totalPaid = milestone.progressList!
          .where((p) => p.parentProgressId == null && p.paymentStatus.toUpperCase() == 'LUNAS')
          .fold(0, (sum, p) => sum + p.paymentAmount);
    } else {
      totalPaid = isPaid ? totalAmount : 0;
    }

    final int remaining = totalAmount - totalPaid;

    if (milestone.isConstruction) {
      if (totalPaid > 0) {
        final bool isFullyPaid = totalPaid >= totalAmount;
        return Container(
          width: double.infinity,
          color: AppColors.successBackground,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  LucideIcons.shieldCheck,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pembayaran Terkonfirmasi',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _formatCurrency(totalPaid.toDouble()),
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.checkCircle2,
                          color: AppColors.success,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isFullyPaid
                                ? 'Seluruh dana milestone berhasil diterima sistem escrow BuildMatch'
                                : 'Dana progres terbayar berhasil diterima sistem escrow BuildMatch (Sisa: ${_formatCurrency(remaining.toDouble())})',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      } else {
        // If not paid at all yet
        return Container(
          width: double.infinity,
          color: AppColors.surfaceCream,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  LucideIcons.banknote,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Termin Pembayaran per Progres',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Text(
                      _formatCurrency(milestone.amountDue),
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              BadgeWidget(
                text: 'Belum Bayar',
                textColor: AppColors.primary,
                backgroundColor: AppColors.surfaceSoft,
                borderColor: Colors.transparent,
                fontSize: 10,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
            ],
          ),
        );
      }
    }

    // Default for non-construction milestones (stays binary like before)
    if (isPaid) {
      return Container(
        width: double.infinity,
        color: AppColors.successBackground,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                LucideIcons.shieldCheck,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pembayaran Terkonfirmasi',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _formatCurrency(milestone.amountDue),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.checkCircle2,
                        color: AppColors.success,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Dana berhasil diterima sistem escrow BuildMatch',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      color: AppColors.surfaceCream,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              LucideIcons.banknote,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Termin Pembayaran',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
                Text(
                  _formatCurrency(milestone.amountDue),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          BadgeWidget(
            text: 'Menunggu',
            textColor: AppColors.primary,
            backgroundColor: AppColors.surfaceSoft,
            borderColor: Colors.transparent,
            fontSize: 10,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge() {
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

    return BadgeWidget(
      text: label,
      textColor: badgeText,
      backgroundColor: badgeBg,
      borderColor: Colors.transparent,
      fontSize: 10,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  BoxDecoration _lineDecoration() {
    if (showGradientLine) {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primary, AppColors.primaryLightGrey],
        ),
      );
    }
    Color lineColor;
    if (milestone.isCompleted) {
      lineColor = AppColors.success;
    } else if (milestone.isInProgress || milestone.isUnderReview) {
      lineColor = AppColors.primaryLight;
    } else {
      lineColor = AppColors.primaryLightGrey;
    }
    return BoxDecoration(color: lineColor);
  }

  String _formatCurrency(double amount) {
    if (amount >= 1000000000) {
      return 'Rp ${(amount / 1000000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(0)}jt';
    } else if (amount >= 1000) {
      return 'Rp ${(amount / 1000).toStringAsFixed(0)}rb';
    }
    return 'Rp ${amount.toStringAsFixed(0)}';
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
                          projectLocation: milestone.uploadAddress ?? '',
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
