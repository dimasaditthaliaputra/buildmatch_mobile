import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/date_formatter.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../config/injection_container.dart';
import '../bloc/portfolio_bloc.dart';
import '../bloc/portfolio_event.dart';
import '../bloc/portfolio_state.dart';

class PortfolioDetailPageProvider extends StatelessWidget {
  final String portfolioId;
  const PortfolioDetailPageProvider({super.key, required this.portfolioId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PortfolioBloc>()..add(LoadPortfolioDetail(portfolioId)),
      child: PortfolioDetailPage(portfolioId: portfolioId),
    );
  }
}

class PortfolioDetailPage extends StatelessWidget {
  final String portfolioId;
  const PortfolioDetailPage({super.key, required this.portfolioId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Detail Portfolio',
        backgroundColor: AppColors.surface,
        showBackButton: true,
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<PortfolioBloc, PortfolioState>(
        builder: (context, state) {
          if (state is PortfolioDetailLoading || state is PortfolioInitial) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          } else if (state is PortfolioDetailError) {
            return Center(child: Text(state.message, style: AppTextStyles.bodyMedium));
          } else if (state is PortfolioDetailLoaded) {
            final portfolio = state.portfolio;
            
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Full Width Header Image
                  if (portfolio.imagePaths.isNotEmpty)
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: _PortfolioImageCarousel(imagePaths: portfolio.imagePaths),
                    )
                  else
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Container(
                        color: AppColors.surfaceSoft,
                        child: const Icon(Icons.image, size: 64, color: AppColors.textSecondary),
                      ),
                    ),
                    
                  // Content Details
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          portfolio.title,
                          style: AppTextStyles.heading2.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              DateFormatter.formatDate(portfolio.createdAt),
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textSecondaryDark,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Deskripsi Proyek',
                          style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          portfolio.description,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textBrown,
                            height: 1.6,
                          ),
                          textAlign: TextAlign.justify,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    ),);
  }
}

class _PortfolioImageCarousel extends StatefulWidget {
  final List<String> imagePaths;
  const _PortfolioImageCarousel({required this.imagePaths});

  @override
  State<_PortfolioImageCarousel> createState() => _PortfolioImageCarouselState();
}

class _PortfolioImageCarouselState extends State<_PortfolioImageCarousel> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          itemCount: widget.imagePaths.length,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          itemBuilder: (context, index) {
            return Image.network(
              widget.imagePaths[index],
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: AppColors.surfaceSoft,
                child: const Icon(Icons.broken_image, color: AppColors.textSecondary),
              ),
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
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
          },
        ),
        if (widget.imagePaths.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                widget.imagePaths.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentIndex == index ? 12 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: _currentIndex == index
                        ? AppColors.primary
                        : Colors.white.withOpacity(0.5),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
