import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../config/injection_container.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/utils/snackbar_utils.dart';
import '../bloc/mitra_profile_bloc.dart';
import '../bloc/mitra_profile_event.dart';
import '../bloc/mitra_profile_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:buildmatch_mobile/features/inbox/domain/usecases/get_or_create_chat_room_usecase.dart';

class MitraProfileDetailPageProvider extends StatelessWidget {
  final String professionalId;
  final String? projectId;
  final String? bidId;

  const MitraProfileDetailPageProvider({
    super.key,
    required this.professionalId,
    this.projectId,
    this.bidId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<MitraProfileBloc>()..add(LoadMitraProfileDetail(professionalId)),
      child: MitraProfileDetailPage(
        professionalId: professionalId,
        projectId: projectId,
        bidId: bidId,
      ),
    );
  }
}

class MitraProfileDetailPage extends StatelessWidget {
  final String professionalId;
  final String? projectId;
  final String? bidId;

  const MitraProfileDetailPage({
    super.key,
    required this.professionalId,
    this.projectId,
    this.bidId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlobalAppBar(
        title: 'Profile Mitra',
        backgroundColor: AppColors.background,
        showBackButton: true,
      ),
      body: BlocConsumer<MitraProfileBloc, MitraProfileState>(
        listenWhen: (prev, curr) =>
            curr is MitraProfileError || curr is MitraBidAccepted,
        listener: (context, state) {
          if (state is MitraProfileError) {
            SnackbarUtils.showError('Terjadi kesalahan');
          } else if (state is MitraBidAccepted) {
            SnackbarUtils.showSuccess('Mitra berhasil terpilih!');
            // Redirect ke mainshell pada tab proyek (initialTab: 1, innerTab: 0)
            context.go('/client-proyek?tab=1&innerTab=0');
          }
        },
        builder: (context, state) {
          if (state is MitraProfileLoading || state is MitraProfileInitial) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          } else if (state is MitraProfileError) {
            return Center(child: Text(state.message, style: AppTextStyles.bodyMedium));
          } else if (state is MitraProfileLoaded || state is MitraBidChoosing) {
            final profile = state is MitraProfileLoaded
                ? state.profile
                : (state as MitraBidChoosing).profile;
            final portfolios = state is MitraProfileLoaded
                ? state.portfolios
                : (state as MitraBidChoosing).portfolios;
            final reviews = state is MitraProfileLoaded
                ? state.reviews
                : (state as MitraBidChoosing).reviews;

            final showBottomBar = projectId != null && bidId != null;
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Image + Floating Card
                        _buildHeader(context, profile),
                        SizedBox(height: context.heightPct(0.04)),
                        
                        // Info Section
                        _buildInfoSection(context, profile),
                        SizedBox(height: context.heightPct(0.02)),
                        
                        // Bio
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
                          child: Text(
                            profile.bio,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondaryDark,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.justify,
                          ),
                        ),
                        SizedBox(height: context.heightPct(0.03)),
                        
                        // Portfolio
                        _buildPortfolioSection(context, portfolios),
                        SizedBox(height: context.heightPct(0.03)),
                        
                        // Reviews
                        _buildReviewsSection(context, reviews),
                        SizedBox(height: context.heightPct(0.04)), // Spacing at the bottom of scroll list
                      ],
                    ),
                  ),
                ),
                if (showBottomBar) _buildBottomBar(context, profile.role, state),
              ],
            );
          }
          return const SizedBox.shrink();
        }
      ),
    );
  }

  Widget _buildHeader(BuildContext context, profile) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          width: double.infinity,
          height: context.heightPct(0.25),
          decoration: BoxDecoration(
            color: AppColors.surfaceSoft,
            image: profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty
              ? DecorationImage(
                  image: NetworkImage(profile.avatarUrl!),
                  fit: BoxFit.cover,
                )
              : null,
          ),
          child: (profile.avatarUrl == null || profile.avatarUrl!.isEmpty)
            ? const Icon(Icons.person, size: 80, color: AppColors.textSecondary)
            : null,
        ),
        Positioned(
          bottom: -context.heightPct(0.03),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: context.widthPct(0.1),
              vertical: context.heightPct(0.015),
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceCream,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ]
            ),
            child: Column(
              children: [
                Text(
                  profile.name,
                  style: AppTextStyles.heading3.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textBrown,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile.role,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textBrown,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoSection(BuildContext context, profile) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informasi ${profile.role}',
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildInfoCard(context, profile.rating.toString(), 'Rating', isPrimary: true),
                _buildInfoCard(context, profile.completedProjects.toString(), 'Proyek Selesai'),
                _buildInfoCard(context, profile.experienceYears.toString(), 'Pengalaman'),
                _buildInfoCard(context, '', profile.location, isIcon: true, icon: Icons.location_on_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, String title, String subtitle, {bool isPrimary = false, bool isIcon = false, IconData? icon}) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.primary : AppColors.surfaceCream,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isIcon) Icon(icon, color: AppColors.primary, size: 20)
            else Text(
              title,
              style: AppTextStyles.heading3.copyWith(
                color: isPrimary ? AppColors.textLight : AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTextStyles.bodySmall.copyWith(
                color: isPrimary ? AppColors.textLight : AppColors.textBrown,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioSection(BuildContext context, portfolios) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Portofolio Galeri',
                style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold),
              ),
              InkWell(
                onTap: () {
                  context.pushNamed(
                    'portfolio-list', 
                    pathParameters: {'professionalId': professionalId},
                  );
                },
                child: Text(
                  'Lihat Semua',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (portfolios.isEmpty)
            _buildEmptyStateCard(
              context,
              'Belum ada portofolio yang dibagikan.',
              Icons.collections_bookmark_outlined,
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: portfolios.length > 6 ? 6 : portfolios.length,
              itemBuilder: (context, index) {
                final port = portfolios[index];
                final hasImage = port.imageUrl != null && port.imageUrl!.isNotEmpty;
                final isNetwork = hasImage && (port.imageUrl!.startsWith('http://') || port.imageUrl!.startsWith('https://'));

                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: AppColors.surfaceSoft,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: hasImage
                      ? (isNetwork
                          ? Image.network(
                              port.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const Center(
                                child: Icon(Icons.broken_image, color: AppColors.textSecondary),
                              ),
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: AppColors.primary,
                                      strokeWidth: 2,
                                    ),
                                  ),
                                );
                              },
                            )
                          : Image.file(
                              File(port.imageUrl!),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const Center(
                                child: Icon(Icons.broken_image, color: AppColors.textSecondary),
                              ),
                            ))
                      : const Center(
                          child: Icon(Icons.image, color: AppColors.textSecondary),
                        ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildReviewsSection(BuildContext context, reviews) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Review Klien',
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (reviews.isEmpty)
            _buildEmptyStateCard(
              context,
              'Belum ada review dari klien.',
              Icons.rate_review_outlined,
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: reviews.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final review = reviews[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCream,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundImage: review.reviewerAvatar != null && review.reviewerAvatar!.isNotEmpty
                              ? NetworkImage(review.reviewerAvatar!)
                              : null,
                            child: (review.reviewerAvatar == null || review.reviewerAvatar!.isEmpty) ? const Icon(Icons.person) : null,
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                review.reviewerName,
                                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Row(
                                children: List.generate(5, (starIndex) {
                                  return Icon(
                                    Icons.star,
                                    size: 14,
                                    color: starIndex < review.rating ? Colors.orange : Colors.grey,
                                  );
                                }),
                              )
                            ],
                          )
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '"${review.text}"',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryDark,
                          height: 1.4,
                        ),
                      )
                    ],
                  ),
                );
              },
            )
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, String role, MitraProfileState state) {
    if (projectId == null || bidId == null) {
      return const SizedBox.shrink();
    }

    final isChoosing = state is MitraBidChoosing;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.widthPct(0.05),
            vertical: context.heightPct(0.02),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: () async {
                  final currentUserId = Supabase.instance.client.auth.currentUser?.id;
                  if (currentUserId == null) {
                    SnackbarUtils.showError('Anda harus login terlebih dahulu');
                    return;
                  }
                  
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  );
                  
                  try {
                    final getOrCreateChatRoomUseCase = sl<GetOrCreateChatRoomUseCase>();
                    final room = await getOrCreateChatRoomUseCase(
                      clientId: currentUserId,
                      professionalId: professionalId,
                      projectId: projectId!,
                    );
                    
                    if (context.mounted) {
                      context.pop();
                      context.pushNamed(
                        'room-chat',
                        pathParameters: {'roomId': room.id},
                        extra: room,
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      context.pop();
                      SnackbarUtils.showError('Gagal membuka chat: $e');
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: isChoosing
                      ? null
                      : () {
                          context.read<MitraProfileBloc>().add(
                                AcceptMitraBid(
                                  bidId: bidId!,
                                  projectId: projectId!,
                                  professionalId: professionalId,
                                  role: role,
                                ),
                              );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: isChoosing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Pilih $role',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textLight,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward, color: AppColors.textLight, size: 20),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyStateCard(BuildContext context, String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCream.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceCream, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: AppColors.primary.withValues(alpha: 0.6),
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textBrown,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
