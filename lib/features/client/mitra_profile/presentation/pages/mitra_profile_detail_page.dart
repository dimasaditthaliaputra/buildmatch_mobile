import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../config/injection_container.dart';
import 'package:go_router/go_router.dart';
import '../bloc/mitra_profile_bloc.dart';
import '../bloc/mitra_profile_event.dart';
import '../bloc/mitra_profile_state.dart';

class MitraProfileDetailPageProvider extends StatelessWidget {
  final String professionalId;
  const MitraProfileDetailPageProvider({super.key, required this.professionalId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<MitraProfileBloc>()..add(LoadMitraProfileDetail(professionalId)),
      child: MitraProfileDetailPage(professionalId: professionalId),
    );
  }
}

class MitraProfileDetailPage extends StatelessWidget {
  final String professionalId;
  const MitraProfileDetailPage({super.key, required this.professionalId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlobalAppBar(
        title: 'Profile Mitra',
        backgroundColor: AppColors.background,
        showBackButton: true,
      ),
      body: BlocBuilder<MitraProfileBloc, MitraProfileState>(
        builder: (context, state) {
          if (state is MitraProfileLoading || state is MitraProfileInitial) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          } else if (state is MitraProfileError) {
            return Center(child: Text(state.message, style: AppTextStyles.bodyMedium));
          } else if (state is MitraProfileLoaded) {
            final profile = state.profile;
            return Stack(
              children: [
                SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.only(bottom: context.heightPct(0.12)), // space for bottom bar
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
                      _buildPortfolioSection(context, state.portfolios),
                      SizedBox(height: context.heightPct(0.03)),
                      
                      // Reviews
                      _buildReviewsSection(context, state.reviews),
                    ],
                  ),
                ),
                
                // Bottom Bar
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _buildBottomBar(context, profile.role),
                ),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoCard(context, profile.rating.toString(), 'Rating', isPrimary: true),
              _buildInfoCard(context, profile.completedProjects.toString(), 'Proyek Selesai'),
              _buildInfoCard(context, profile.experienceYears.toString(), 'Pengalaman'),
              _buildInfoCard(context, profile.location, 'Jakarta', isIcon: true, icon: Icons.location_on_outlined),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, String title, String subtitle, {bool isPrimary = false, bool isIcon = false, IconData? icon}) {
    return Container(
      width: context.widthPct(0.2),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isPrimary ? AppColors.primary : AppColors.surfaceCream,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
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
          ),
        ],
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
            const Text("Belum ada portofolio")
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
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: AppColors.surfaceSoft,
                    image: port.imageUrl != null && port.imageUrl!.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(port.imageUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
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
            const Text("Belum ada review")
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

  Widget _buildBottomBar(BuildContext context, String role) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.widthPct(0.05),
        vertical: context.heightPct(0.02),
      ),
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Row(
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
    );
  }
}
