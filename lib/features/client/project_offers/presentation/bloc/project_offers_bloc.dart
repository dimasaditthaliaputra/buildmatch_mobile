import 'package:buildmatch_mobile/features/inbox/domain/usecases/get_or_create_chat_room_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/project_offers_usecases.dart';
import 'project_offers_event.dart';
import 'project_offers_state.dart';

class ProjectOffersBloc extends Bloc<ProjectOffersEvent, ProjectOffersState> {
  final GetProjectOffersUseCase getProjectOffersUseCase;
  final AcceptBidUseCase acceptBidUseCase;
  final GetOrCreateChatRoomUseCase getOrCreateChatRoomUseCase;

  ProjectOffersBloc({
    required this.getProjectOffersUseCase,
    required this.acceptBidUseCase,
    required this.getOrCreateChatRoomUseCase,
  }) : super(ProjectOffersInitial()) {
    on<LoadProjectOffers>(_onLoadProjectOffers);
    on<RefreshProjectOffers>(_onRefreshProjectOffers);
    on<SearchProjectOffers>(_onSearchProjectOffers);
    on<AcceptProjectBid>(_onAcceptProjectBid);
    on<CreateOrGetChatRoomEvent>(_onCreateOrGetChatRoom);
  }

  Future<void> _onLoadProjectOffers(
    LoadProjectOffers event,
    Emitter<ProjectOffersState> emit,
  ) async {
    emit(ProjectOffersLoading());
    await _fetchOffers(event.projectId, emit);
  }

  Future<void> _onRefreshProjectOffers(
    RefreshProjectOffers event,
    Emitter<ProjectOffersState> emit,
  ) async {
    // Tidak emit loading agar RefreshIndicator handle sendiri
    await _fetchOffers(event.projectId, emit);
  }

  Future<void> _fetchOffers(String projectId, Emitter<ProjectOffersState> emit) async {
    try {
      final offers = await getProjectOffersUseCase(projectId);
      emit(ProjectOffersLoaded(
        offers: offers,
        filteredOffers: offers,
      ));
    } catch (_) {
      emit(const ProjectOffersError(message: 'Terjadi kesalahan'));
    }
  }

  void _onSearchProjectOffers(
    SearchProjectOffers event,
    Emitter<ProjectOffersState> emit,
  ) {
    final currentState = state;
    if (currentState is ProjectOffersLoaded) {
      final query = event.query.toLowerCase();
      final filtered = query.isEmpty
          ? currentState.offers
          : currentState.offers
              .where((o) =>
                  o.professionalName.toLowerCase().contains(query) ||
                  (o.coverLetter?.toLowerCase().contains(query) ?? false))
              .toList();

      emit(currentState.copyWith(
        filteredOffers: filtered,
        searchQuery: event.query,
      ));
    }
  }

  Future<void> _onAcceptProjectBid(
    AcceptProjectBid event,
    Emitter<ProjectOffersState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ProjectOffersLoaded) return;

    // Tandai bid ini sedang diproses
    emit(currentState.copyWith(
      processingBids: {...currentState.processingBids, event.bidId},
    ));

    try {
      // Cari offer yang bersangkutan
      final offer = currentState.offers.firstWhere((o) => o.id == event.bidId);

      await acceptBidUseCase(
        bidId: event.bidId,
        projectId: event.projectId,
        professionalId: offer.professionalId,
        role: offer.role,
      );

      // Update project: set status in_progress + FK architect/contractor sesuai role
      // Hapus dari processing set dan reload data
      emit(currentState.copyWith(
        processingBids: currentState.processingBids.difference({event.bidId}),
      ));

      // Emit accepted state agar UI bisa handle snackbar/navigasi
      emit(ProjectBidAccepted(bidId: event.bidId));

      // Reload data agar status terbaru dari server
      await _fetchOffers(event.projectId, emit);
    } catch (_) {
      final newProcessing = Set<String>.from(currentState.processingBids)
        ..remove(event.bidId);
      emit(currentState.copyWith(processingBids: newProcessing));
      emit(const ProjectOffersError(message: 'Terjadi kesalahan'));
    }
  }

  Future<void> _onCreateOrGetChatRoom(
    CreateOrGetChatRoomEvent event,
    Emitter<ProjectOffersState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ProjectOffersLoaded) return;
    
    // Simpan state saat ini, dan tampilkan loading state agar UI bisa menunjukkan progress (opsional)
    // Atau kita bisa emit state ini tapi tambahkan flag isCreatingChatRoom jika diperlukan
    
    try {
      final room = await getOrCreateChatRoomUseCase(
        clientId: event.clientId,
        professionalId: event.professionalId,
        projectId: event.projectId,
      );
      
      // Emit state chat room ready
      emit(ChatRoomReady(roomId: room.id, roomEntity: room));
      
      // Kembalikan state ke loaded
      emit(currentState);
    } catch (_) {
      emit(const ProjectOffersError(message: 'Terjadi kesalahan'));
      emit(currentState); // Revert to loaded
    }
  }
}
