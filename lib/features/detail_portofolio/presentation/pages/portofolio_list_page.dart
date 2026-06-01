import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/widgets/main_button.dart';

import '../../domain/entities/portofolio_entity.dart';
import '../bloc/portofolio_bloc.dart';

class PortofolioListPageProvider extends StatelessWidget {
  final String? professionalId;
  final String? role;

  const PortofolioListPageProvider({
    super.key,
    this.professionalId,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<PortofolioBloc>()
        ..add(LoadPortofolios(
          professionalId: professionalId,
          role: role,
        )),
      child: PortofolioListPage(
        professionalId: professionalId,
        role: role,
      ),
    );
  }
}

class PortofolioListPage extends StatefulWidget {
  final String? professionalId;
  final String? role;

  const PortofolioListPage({
    super.key,
    this.professionalId,
    this.role,
  });

  @override
  State<PortofolioListPage> createState() => _PortofolioListPageState();
}

class _PortofolioListPageState extends State<PortofolioListPage> {
  Future<void> _onRefresh(BuildContext context) async {
    context.read<PortofolioBloc>().add(LoadPortofolios(
          professionalId: widget.professionalId,
          role: widget.role,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final double horizontalPadding = context.widthPct(0.05);

    return BlocBuilder<PortofolioBloc, PortofolioState>(
      builder: (context, state) {
        final bool isArchitect = state.roleName == 'arsitek';
        final Color activePrimaryColor = isArchitect 
            ? AppColors.architectPrimary 
            : AppColors.contractorPrimary;

        final Color activeBgColor = isArchitect 
            ? AppColors.architectBg 
            : AppColors.contractorBg;

        final String activeRoleTitle = isArchitect 
            ? 'Portofolio Arsitek' 
            : 'Portofolio Kontraktor';

        Widget bodyContent;

        if (state.loadListStatus == PortofolioLoadStatus.loading) {
          bodyContent = _buildSkeletonLoading(horizontalPadding);
        } else if (state.loadListStatus == PortofolioLoadStatus.failure) {
          bodyContent = _buildErrorState(state.errorMessage ?? 'Gagal memuat portofolio', () => _onRefresh(context));
        } else if (state.portfolios.isEmpty) {
          bodyContent = _buildEmptyState(isArchitect, activePrimaryColor, context);
        } else {
          bodyContent = RefreshIndicator(
            onRefresh: () => _onRefresh(context),
            color: activePrimaryColor,
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 16),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: state.portfolios.length,
              itemBuilder: (context, index) {
                final portfolio = state.portfolios[index];
                return _buildPortfolioCard(portfolio, activePrimaryColor, activeBgColor, context);
              },
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: GlobalAppBar(
            title: activeRoleTitle,
            backgroundColor: AppColors.background,
          ),
          body: bodyContent,
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              context.push('/detail-portofolio/form').then((shouldRefresh) {
                if (shouldRefresh == true && context.mounted) {
                  _onRefresh(context);
                }
              });
            },
            backgroundColor: activePrimaryColor,
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: const Icon(LucideIcons.plus, color: Colors.white),
          ),
        );
      },
    );
  }

  Widget _buildPortfolioCard(
    PortofolioEntity portfolio,
    Color activeColor,
    Color activeBg,
    BuildContext context,
  ) {
    final hasImages = portfolio.imagePaths.isNotEmpty;
    final firstImage = hasImages ? portfolio.imagePaths.first : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            context.push('/detail-portofolio/form', extra: portfolio).then((shouldRefresh) {
              if (shouldRefresh == true && context.mounted) {
                _onRefresh(context);
              }
            });
          },
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Thumbnail Gambar Portofolio
                Container(
                  width: 100,
                  color: activeBg,
                  child: hasImages
                      ? Image.network(
                          firstImage,
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => Icon(
                            LucideIcons.imageOff,
                            color: activeColor.withValues(alpha: 0.4),
                          ),
                        )
                      : Icon(
                          LucideIcons.folderClosed,
                          color: activeColor.withValues(alpha: 0.5),
                          size: 32,
                        ),
                ),
                
                // Info Portofolio
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          portfolio.judul,
                          style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          portfolio.deskripsi,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryDark,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'Edit Detail',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: activeColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              LucideIcons.chevronRight,
                              color: activeColor,
                              size: 14,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonLoading(double horizontalPadding) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 16),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: GlobalSkeleton.card(height: 110),
        );
      },
    );
  }

  Widget _buildEmptyState(bool isArchitect, Color activeColor, BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: activeColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isArchitect ? LucideIcons.palette : LucideIcons.hammer,
                size: 64,
                color: activeColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Portofolio Masih Kosong',
              style: AppTextStyles.heading2.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              isArchitect
                  ? 'Ayo publikasikan karya-karya rancangan villa, rumah, atau layout interior hebat Anda di sini!'
                  : 'Tunjukkan hasil kerja konstruksi fisik, perbaikan, dan keahlian lapangan proyek yang telah Anda selesaikan!',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondaryDark),
            ),
            const SizedBox(height: 32),
            MainButton(
              text: 'Tambah Proyek Pertama',
              icon: LucideIcons.plus,
              borderRadius: 24,
              backgroundColor: activeColor,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              onPressed: () {
                context.push('/detail-portofolio/form').then((shouldRefresh) {
                  if (shouldRefresh == true && context.mounted) {
                    _onRefresh(context);
                  }
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.alertTriangle, size: 48, color: AppColors.error),
            const SizedBox(height: 16),
            Text('Terjadi Kesalahan', style: AppTextStyles.heading3),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondaryDark),
            ),
            const SizedBox(height: 24),
            MainButton(text: 'Coba Lagi', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
