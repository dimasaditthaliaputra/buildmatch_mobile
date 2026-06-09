import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../core/widgets/global_skeleton.dart';
import '../../../../../config/injection_container.dart';
import '../../presentation/bloc/project_offers_bloc.dart';
import '../../presentation/bloc/project_offers_event.dart';
import '../../presentation/bloc/project_offers_state.dart';
import '../widgets/offer_card_widget.dart';
import '../../../project/presentation/widgets/project_empty_state_widget.dart';

// ── Provider Wrapper ──────────────────────────────────────────────────────────
class PenawaranProjectPageWrapper extends StatelessWidget {
  final String projectId;

  const PenawaranProjectPageWrapper({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<ProjectOffersBloc>()..add(LoadProjectOffers(projectId: projectId)),
      child: PenawaranProjectPage(projectId: projectId),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class PenawaranProjectPage extends StatefulWidget {
  final String projectId;

  const PenawaranProjectPage({super.key, required this.projectId});

  @override
  State<PenawaranProjectPage> createState() => _PenawaranProjectPageState();
}

class _PenawaranProjectPageState extends State<PenawaranProjectPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: context.bottomPadding + 16,
          left: 16,
          right: 16,
        ),
      ),
    );
  }

  Future<void> _onRefresh() async {
    context
        .read<ProjectOffersBloc>()
        .add(RefreshProjectOffers(projectId: widget.projectId));
    await Future.delayed(const Duration(milliseconds: 800));
  }

  @override
  Widget build(BuildContext context) {
    final double padH = context.widthPct(0.06).clamp(16.0, 24.0);
    final double padV = context.heightPct(0.01).clamp(8.0, 16.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Daftar Penawaran',
        backgroundColor: AppColors.background,
        showBackButton: true,
      ),
      body: BlocConsumer<ProjectOffersBloc, ProjectOffersState>(
        listenWhen: (prev, curr) =>
            curr is ProjectOffersError || curr is ProjectBidAccepted || curr is ChatRoomReady,
        listener: (context, state) {
          if (state is ProjectOffersError) {
            _showError(state.message);
          } else if (state is ProjectBidAccepted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Penawaran berhasil dipilih!'),
                backgroundColor: AppColors.primaryGreen,
                behavior: SnackBarBehavior.floating,
                margin: EdgeInsets.only(
                  bottom: context.bottomPadding + 16,
                  left: 16,
                  right: 16,
                ),
              ),
            );
          } else if (state is ChatRoomReady) {
            context.pushNamed(
              'room-chat',
              pathParameters: {'roomId': state.roomId},
              extra: state.roomEntity,
            );
          }
        },
        builder: (context, state) {
          return Column(
            children: [
              // ── Search Bar ─────────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(padH, padV, padH, 0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (query) {
                    context.read<ProjectOffersBloc>().add(
                          SearchProjectOffers(query: query),
                        );
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari penawaran...',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondaryDark,
                    ),
                    prefixIcon: const Icon(Icons.search, color: AppColors.primaryGrey),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),

              SizedBox(height: padV),

              // ── Content ────────────────────────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  onRefresh: _onRefresh,
                  child: _buildContent(context, state, padH, padV),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ProjectOffersState state,
    double padH,
    double padV,
  ) {
    if (state is ProjectOffersLoading) {
      return _buildSkeleton(padH, padV);
    }

    if (state is ProjectOffersLoaded || state is ProjectBidAccepted || state is ChatRoomReady) {
      // Jika state sementara ProjectBidAccepted atau ChatRoomReady, pakai loaded state sebelumnya via BlocBuilder ulang
      if (state is ProjectOffersLoaded) {
        return _buildList(context, state, padH, padV);
      }
    }

    // State initial atau lainnya — tampilkan skeleton scrollable agar pull-to-refresh tetap bisa
    return _buildSkeleton(padH, padV);
  }

  Widget _buildSkeleton(double padH, double padV) {
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(padH, padV, padH, padV + context.bottomPadding),
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      itemCount: 3,
      itemBuilder: (context, _) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            GlobalSkeleton.card(height: 200),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    ProjectOffersLoaded state,
    double padH,
    double padV,
  ) {
    final offers = state.filteredOffers;

    if (offers.isEmpty) {
      final isSearching = state.searchQuery.isNotEmpty;
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            child: SizedBox(
              height: constraints.maxHeight,
              child: Column(
                children: [
                  const Spacer(),
                  ProjectEmptyStateWidget(
                    title: isSearching ? 'Tidak Ditemukan' : 'Belum Ada Penawaran',
                    subtitle: isSearching
                        ? 'Penawaran dengan kata kunci tersebut\ntidak ditemukan.'
                        : 'Penawaran dari profesional\nakan muncul di sini setelah\nmereka mengirimkan penawaran.',
                  ),
                  const Spacer(),
                ],
              ),
            ),
          );
        },
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(padH, padV, padH, padV + context.bottomPadding),
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      itemCount: offers.length,
      itemBuilder: (context, index) {
        final offer = offers[index];
        return OfferCardWidget(
          offer: offer,
          projectId: widget.projectId,
          onProfileTap: () async {
            final didUpdate = await context.pushNamed<bool>(
              'mitra-profile',
              pathParameters: {'professionalId': offer.professionalId},
              queryParameters: {
                'projectId': widget.projectId,
                'bidId': offer.id,
              },
            );
            if (didUpdate == true && context.mounted) {
              context
                  .read<ProjectOffersBloc>()
                  .add(RefreshProjectOffers(projectId: widget.projectId));
            }
          },
        );
      },
    );
  }
}
