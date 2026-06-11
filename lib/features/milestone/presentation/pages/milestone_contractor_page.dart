import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/main_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../bloc/milestone_contractor_bloc.dart';
import '../bloc/milestone_contractor_event.dart';
import '../bloc/milestone_contractor_state.dart';
import '../../domain/entities/milestone_entity.dart';
import '../../domain/entities/progress_entity.dart';
import '../../../contractor/domain/entities/contractor_project_list_entity.dart';
import '../widgets/milestone_document_widget.dart';
import '../widgets/milestone_header_widget.dart';
import '../widgets/milestone_timeline_item_widget.dart';
import '../widgets/revision_request_card.dart';
import '../../../../core/widgets/global_skeleton.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../features/inbox/domain/usecases/get_or_create_chat_room_usecase.dart';

class MilestoneContractorProvider extends StatelessWidget {
  final ContractorProjectListEntity? project;
  const MilestoneContractorProvider({super.key, this.project});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<MilestoneContractorBloc>(),
      child: MilestoneContractorPage(project: project),
    );
  }
}

class MilestoneContractorPage extends StatefulWidget {
  final ContractorProjectListEntity? project;
  const MilestoneContractorPage({super.key, this.project});

  @override
  State<MilestoneContractorPage> createState() =>
      _MilestoneContractorPageState();
}

class _MilestoneContractorPageState extends State<MilestoneContractorPage> {
  @override
  void initState() {
    super.initState();
    context.read<MilestoneContractorBloc>().add(
      LoadMilestoneContractorData(projectId: widget.project?.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MilestoneContractorBloc, MilestoneContractorState>(
      builder: (context, state) {
        Widget bodyWidget = const SizedBox.shrink();
        Widget? bottomNavWidget;

        if (state is MilestoneContractorLoading) {
          bodyWidget = SingleChildScrollView(
            child: Column(
              children: [
                GlobalSkeleton(
                  child: Container(
                    height: 250,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(32),
                        bottomRight: Radius.circular(32),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GlobalSkeleton.text(width: 150, height: 24),
                          GlobalSkeleton.text(width: 100, height: 16),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 3,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: GlobalSkeleton.card(height: 160),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else if (state is MilestoneContractorError) {
          bodyWidget = SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.7,
              alignment: Alignment.center,
              child: Text('Error: ${state.message}'),
            ),
          );
        } else if (state is MilestoneContractorLoaded) {
          var allMilestones = state.milestones;

          var milestones = allMilestones
              .where((m) => m.parentMilestoneId == null)
              .toList();

          if (widget.project?.status == ProjectStatus.selesai) {
            milestones = milestones.map((m) {
              final updatedProgressList = m.progressList?.map((p) {
                return ProgressEntity(
                  id: p.id,
                  title: p.title,
                  description: p.description,
                  percentage: p.percentage,
                  evidencePhotos: p.evidencePhotos,
                  paymentStatus: 'LUNAS',
                  paymentAmount: p.paymentAmount,
                );
              }).toList();

              return MilestoneEntity(
                id: m.id,
                title: m.title,
                description: m.description,
                status: 'SELESAI',
                isConstruction: m.isConstruction,
                paymentAmount: m.paymentAmount,
                paymentStatus: m.paymentAmount > 0 || m.paymentStatus.isNotEmpty
                    ? 'LUNAS'
                    : m.paymentStatus,
                evidencePhotos: m.evidencePhotos,
                progressList: updatedProgressList,
                completionPercentage: 1.0,
                reportNote: m.reportNote,
                isDp: m.isDp,
                parentMilestoneId: m.parentMilestoneId,
                revisionDescription: m.revisionDescription,
                reportedBy: m.reportedBy,
                latitude: m.latitude,
                longitude: m.longitude,
                uploadAddress: m.uploadAddress,
              );
            }).toList();
          } else {
            List<MilestoneEntity> computedMilestones = [];
            bool canStartNext = true;
            for (var m in milestones) {
              if (!canStartNext) {
                computedMilestones.add(
                  MilestoneEntity(
                    id: m.id,
                    title: m.title,
                    description: m.description,
                    status: 'BELUM MULAI',
                    isConstruction: m.isConstruction,
                    paymentAmount: m.paymentAmount,
                    paymentStatus: m.paymentStatus,
                    evidencePhotos: m.evidencePhotos,
                    progressList: m.progressList,
                    completionPercentage: m.completionPercentage,
                    reportNote: m.reportNote,
                    isDp: m.isDp,
                    parentMilestoneId: m.parentMilestoneId,
                    revisionDescription: m.revisionDescription,
                    reportedBy: m.reportedBy,
                    latitude: m.latitude,
                    longitude: m.longitude,
                    uploadAddress: m.uploadAddress,
                  ),
                );
              } else {
                String newStatus = m.status;
                if (m.status == 'BELUM MULAI') {
                  newStatus = 'MENUNGGU';
                }

                if (newStatus != m.status) {
                  computedMilestones.add(
                    MilestoneEntity(
                      id: m.id,
                      title: m.title,
                      description: m.description,
                      status: newStatus,
                      isConstruction: m.isConstruction,
                      paymentAmount: m.paymentAmount,
                      paymentStatus: m.paymentStatus,
                      evidencePhotos: m.evidencePhotos,
                      progressList: m.progressList,
                      completionPercentage: m.completionPercentage,
                      reportNote: m.reportNote,
                      isDp: m.isDp,
                      parentMilestoneId: m.parentMilestoneId,
                      revisionDescription: m.revisionDescription,
                      reportedBy: m.reportedBy,
                      latitude: m.latitude,
                      longitude: m.longitude,
                      uploadAddress: m.uploadAddress,
                    ),
                  );
                } else {
                  computedMilestones.add(m);
                }

                bool isSelesai = m.status == 'SELESAI';
                bool isPaymentDone =
                    (m.paymentAmount <= 0 && m.paymentStatus.isEmpty) ||
                    m.paymentStatus == 'LUNAS';
                canStartNext = isSelesai && isPaymentDone;
              }
            }
            milestones = computedMilestones;
          }

          if (milestones.isEmpty) {
            bodyWidget = _buildEmptyState(context);
            bottomNavWidget = SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: MainButton(
                  text: 'Buat Milestone',
                  icon: Icons.add_circle_outline,
                  backgroundColor: AppColors.primary,
                  onPressed: () async {
                    await context.push(
                      '/contractor-milestone-form',
                      extra: {
                        'projectId': widget.project?.id ?? '',
                        'totalNilaiKontrak':
                            widget.project?.totalNilaiKontrak ?? 0.0,
                      },
                    );
                    if (context.mounted) {
                      context.read<MilestoneContractorBloc>().add(
                        LoadMilestoneContractorData(
                          projectId: widget.project?.id,
                        ),
                      );
                    }
                  },
                ),
              ),
            );
          } else {
            // Find currently running milestone
            MilestoneEntity? activeMilestone;
            int activeIndex = -1;
            for (int i = 0; i < milestones.length; i++) {
              if (milestones[i].status == 'MENUNGGU' ||
                  milestones[i].status == 'IN PROGRESS' ||
                  milestones[i].status == 'UNDER REVIEW' ||
                  milestones[i].status == 'REJECTED') {
                activeMilestone = milestones[i];
                activeIndex = i;
                break;
              }
            }
            // Fallback 1: First 'BELUM MULAI' milestone
            if (activeMilestone == null) {
              for (int i = 0; i < milestones.length; i++) {
                if (milestones[i].status == 'BELUM MULAI') {
                  activeMilestone = milestones[i];
                  activeIndex = i;
                  break;
                }
              }
            }
            // Fallback 2: Last completed milestone
            if (activeMilestone == null && milestones.isNotEmpty) {
              activeMilestone = milestones.last;
              activeIndex = milestones.length - 1;
            }

            final allCompleted =
                milestones.isNotEmpty &&
                milestones.every((m) => m.status == 'SELESAI');
            final remainingPhases = allCompleted
                ? 0
                : (activeIndex != -1 ? (milestones.length - activeIndex) : 0);

            final totalBudget = milestones.fold<double>(
              0.0,
              (sum, m) => sum + m.paymentAmount,
            );

            bodyWidget = SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  MilestoneHeaderWidget(
                    activeMilestone: activeMilestone,
                    remainingPhases: remainingPhases,
                    project: widget.project,
                    activePhaseNumber: activeIndex != -1
                        ? activeIndex + 1
                        : null,
                    totalBudget: totalBudget,
                  ),

                  const SizedBox(height: 20),

                  // Timeline Content
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(
                          title: 'Timeline Milestone',
                        ),
                        const SizedBox(height: 16),

                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: milestones.length,
                          itemBuilder: (context, index) {
                            final milestone = milestones[index];
                            final isLast = index == milestones.length - 1;

                            // Check if line should be gradient (from running/MENUNGGU to not-yet-running/BELUM MULAI)
                            bool showGradientLine = false;
                            if (!isLast) {
                              final nextMilestone = milestones[index + 1];
                              if ((milestone.status == 'MENUNGGU' ||
                                      milestone.status == 'IN PROGRESS' ||
                                      milestone.status == 'UNDER REVIEW' ||
                                      milestone.status == 'REJECTED') &&
                                  nextMilestone.status == 'BELUM MULAI') {
                                showGradientLine = true;
                              }
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MilestoneTimelineItemWidget(
                                  milestone: milestone,
                                  isLast: isLast,
                                  showGradientLine: showGradientLine,
                                  projectLocation: widget.project?.location,
                                  phaseNumber: index + 1,
                                  onAddProgressPressed: () async {
                                    await context.push(
                                      '/contractor-add-progres',
                                      extra: {
                                        'milestone_id': milestone.id,
                                        'progresSebelumnya':
                                            milestone.completionPercentage,
                                        'paymentAmount':
                                            milestone.paymentAmount,
                                        'isConstruction':
                                            milestone.isConstruction,
                                      },
                                    );
                                    if (widget.project?.id != null &&
                                        context.mounted) {
                                      context
                                          .read<MilestoneContractorBloc>()
                                          .add(
                                            LoadMilestoneContractorData(
                                              projectId: widget.project!.id,
                                            ),
                                          );
                                    }
                                  },
                                  onSaveProof:
                                      (
                                        combinedEvidence,
                                        reportNote,
                                        percentage,
                                        locationMetadata,
                                      ) {
                                        if (widget.project?.id != null) {
                                          context
                                              .read<MilestoneContractorBloc>()
                                              .add(
                                                SaveMilestoneProof(
                                                  milestoneId: milestone.id,
                                                  evidencePhotos: combinedEvidence,
                                                  reportNote: reportNote,
                                                  completionPercentage: percentage,
                                                  projectId: widget.project!.id,
                                                  latitude: locationMetadata != null ? double.tryParse(locationMetadata.latitude) : null,
                                                  longitude: locationMetadata != null ? double.tryParse(locationMetadata.longitude) : null,
                                                  uploadAddress: locationMetadata?.jalan,
                                                ),
                                              );
                                        }
                                      },
                                  onProgressRevisionCompleted:
                                      (revisionProgressId, parentProgressId) {
                                        context
                                            .read<MilestoneContractorBloc>()
                                            .add(
                                              MarkProgressRevisionCompleted(
                                                revisionProgressId:
                                                    revisionProgressId,
                                                parentProgressId:
                                                    parentProgressId,
                                                projectId: widget.project?.id,
                                              ),
                                            );
                                      },
                                ),
                                ...allMilestones
                                    .where(
                                      (rev) =>
                                          rev.parentMilestoneId == milestone.id,
                                    )
                                    .map((revision) {
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          left: 42,
                                          bottom: 24,
                                        ),
                                        child: RevisionRequestCard(
                                          title: 'Revisi Diminta Klien',
                                          description:
                                              revision
                                                      .revisionDescription
                                                      ?.isNotEmpty ==
                                                  true
                                              ? revision.revisionDescription!
                                              : 'Klien meminta revisi, tetapi deskripsi revisi belum tersedia.',
                                          isRejected:
                                              revision.status == 'REJECTED' ||
                                              revision.status == 'rejected',
                                          onChatPressed: () async {
                                            try {
                                              final currentUserId =
                                                  Supabase
                                                      .instance
                                                      .client
                                                      .auth
                                                      .currentUser
                                                      ?.id ??
                                                  '';
                                              final getOrCreateChatRoomUseCase =
                                                  sl<
                                                    GetOrCreateChatRoomUseCase
                                                  >();
                                              final room =
                                                  await getOrCreateChatRoomUseCase(
                                                    clientId:
                                                        widget
                                                            .project
                                                            ?.clientId ??
                                                        '',
                                                    professionalId:
                                                        currentUserId,
                                                    projectId:
                                                        widget.project?.id ??
                                                        '',
                                                  );
                                              if (context.mounted) {
                                                context.pushNamed(
                                                  'room-chat',
                                                  pathParameters: {
                                                    'roomId': room.id,
                                                  },
                                                  extra: room,
                                                );
                                              }
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Gagal membuka chat: $e',
                                                    ),
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                          onRevisionCompleted: () {
                                            context
                                                .read<MilestoneContractorBloc>()
                                                .add(
                                                  MarkMilestoneRevisionCompleted(
                                                    revisionMilestoneId:
                                                        revision.id,
                                                    parentMilestoneId:
                                                        milestone.id,
                                                    projectId:
                                                        widget.project?.id,
                                                  ),
                                                );
                                          },
                                        ),
                                      );
                                    })
                                    .toList(),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Documents Section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: MilestoneDocumentWidget(
                      projectId: widget.project?.id ?? '',
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            );

            final isFinished =
                milestones.isNotEmpty &&
                milestones.every((m) => m.status == 'SELESAI');

            bottomNavWidget = SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: MainButton(
                  text: 'Beri Ulasan Untuk Klien',
                  icon: Icons.send_outlined,
                  backgroundColor: isFinished
                      ? AppColors.primary
                      : AppColors.primaryGrey,
                  textColor: isFinished
                      ? Colors.white
                      : AppColors.textLight.withOpacity(0.8),
                  onPressed: isFinished
                      ? () {
                          context.push(
                            '/rating?role=client',
                            extra: {
                              'clientId': widget.project?.id ?? '',
                              'clientName': widget.project?.clientName ?? '',
                            },
                          );
                        }
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Selesaikan semua milestone terlebih dahulu untuk memberikan ulasan.',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                ),
              ),
            );
          }
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: const GlobalAppBar(
            title: 'Milestone Proyek',
            centerTitle: false,
            showBackButton: true,
            backgroundColor: AppColors.surface,
          ),
          body: RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.surface,
            onRefresh: () async {
              context.read<MilestoneContractorBloc>().add(
                    LoadMilestoneContractorData(projectId: widget.project?.id),
                  );
              await context.read<MilestoneContractorBloc>().stream.firstWhere(
                    (state) =>
                        state is MilestoneContractorLoaded ||
                        state is MilestoneContractorError,
                  );
            },
            child: bodyWidget,
          ),
          bottomNavigationBar: bottomNavWidget,
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          MilestoneHeaderWidget(
            activeMilestone: null,
            remainingPhases: 0,
            project: widget.project,
          ),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfacePale,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surfaceCream, width: 2),
                  ),
                  child: const Icon(
                    Icons.view_timeline_outlined,
                    size: 80,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Belum Ada Milestone',
                  style: AppTextStyles.heading2.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Proyek ini belum memiliki rencana milestone. Silakan buat milestone baru untuk membagi proyek menjadi beberapa fase pengerjaan dan mempermudah pelaporan progres ke klien.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondaryDark,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(color: AppColors.primaryLightGrey),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppColors.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Kontraktor wajib membuat milestone di awal proyek sebelum mengajukan klaim pembayaran termin.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
