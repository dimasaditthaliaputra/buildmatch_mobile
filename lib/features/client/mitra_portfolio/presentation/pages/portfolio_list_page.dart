import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/date_formatter.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../core/widgets/global_skeleton.dart';
import '../../../../../config/injection_container.dart';
import '../bloc/portfolio_bloc.dart';
import '../bloc/portfolio_event.dart';
import '../bloc/portfolio_state.dart';

class PortfolioListPageProvider extends StatelessWidget {
  final String professionalId;
  const PortfolioListPageProvider({super.key, required this.professionalId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PortfolioBloc>()..add(LoadPortfolios(professionalId: professionalId)),
      child: PortfolioListPage(professionalId: professionalId),
    );
  }
}

class PortfolioListPage extends StatefulWidget {
  final String professionalId;
  const PortfolioListPage({super.key, required this.professionalId});

  @override
  State<PortfolioListPage> createState() => _PortfolioListPageState();
}

class _PortfolioListPageState extends State<PortfolioListPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<PortfolioBloc>().add(LoadMorePortfolios(widget.professionalId));
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    context.read<PortfolioBloc>().add(LoadPortfolios(
          professionalId: widget.professionalId,
          isRefresh: true,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Portfolio',
        backgroundColor: AppColors.background,
        showBackButton: true,
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<PortfolioBloc, PortfolioState>(
        builder: (context, state) {
          if (state is PortfolioInitial || state is PortfolioLoading) {
            return _buildSkeletonLoading();
          } else if (state is PortfolioError) {
            return _buildErrorState(state.message);
          } else if (state is PortfolioLoaded) {
            if (state.portfolios.isEmpty) {
              return _buildEmptyState();
            }

            return RefreshIndicator(
              onRefresh: _onRefresh,
              color: AppColors.primary,
              child: ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.all(20),
                itemCount: state.hasReachedMax
                    ? state.portfolios.length
                    : state.portfolios.length + 1,
                separatorBuilder: (context, index) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  if (index >= state.portfolios.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(color: AppColors.primary),
                      ),
                    );
                  }

                  final portfolio = state.portfolios[index];
                  return _buildPortfolioCard(portfolio);
                },
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    ),);
  }

  Widget _buildPortfolioCard(portfolio) {
    return InkWell(
      onTap: () {
        context.pushNamed(
          'portfolio-detail',
          pathParameters: {'portfolioId': portfolio.id},
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Builder(
              builder: (context) {
                final hasImage = portfolio.imageUrl != null && portfolio.imageUrl!.isNotEmpty;
                final isNetwork = hasImage && (portfolio.imageUrl!.startsWith('http://') || portfolio.imageUrl!.startsWith('https://'));

                if (!hasImage) {
                  return Container(
                    width: double.infinity,
                    height: 180,
                    color: AppColors.surfaceSoft,
                    child: const Icon(Icons.image, size: 48, color: AppColors.textSecondary),
                  );
                }

                if (isNetwork) {
                  return Image.network(
                    portfolio.imageUrl!,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: double.infinity,
                      height: 180,
                      color: AppColors.surfaceSoft,
                      child: const Icon(Icons.broken_image, color: AppColors.textSecondary),
                    ),
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        width: double.infinity,
                        height: 180,
                        color: AppColors.surfaceSoft,
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                            strokeWidth: 2,
                          ),
                        ),
                      );
                    },
                  );
                } else {
                  return Image.file(
                    File(portfolio.imageUrl!),
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: double.infinity,
                      height: 180,
                      color: AppColors.surfaceSoft,
                      child: const Icon(Icons.broken_image, color: AppColors.textSecondary),
                    ),
                  );
                }
              },
            ),
              
            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    portfolio.title,
                    style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    portfolio.description,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryDark,
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    DateFormatter.formatDate(portfolio.createdAt),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: 4,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlobalSkeleton.card(height: 180, borderRadius: 16), // Mock image
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GlobalSkeleton.text(width: 200, height: 20), // Title
                    const SizedBox(height: 8),
                    GlobalSkeleton.text(height: 14), // Desc 1
                    const SizedBox(height: 4),
                    GlobalSkeleton.text(height: 14), // Desc 2
                    const SizedBox(height: 4),
                    GlobalSkeleton.text(width: 150, height: 14), // Desc 3
                    const SizedBox(height: 12),
                    GlobalSkeleton.text(width: 100, height: 12), // Date
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library_outlined, size: 80, color: AppColors.primaryUltraLightGrey),
          const SizedBox(height: 16),
          Text(
            'Belum ada portfolio',
            style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Portfolio yang telah dibuat akan muncul di sini',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: 16),
            Text(
              'Gagal Memuat',
              style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _onRefresh,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Coba Lagi', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
