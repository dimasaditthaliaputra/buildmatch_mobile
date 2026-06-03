import 'package:equatable/equatable.dart';
import '../../domain/entities/project_offer_entity.dart';

abstract class ProjectOffersState extends Equatable {
  const ProjectOffersState();

  @override
  List<Object?> get props => [];
}

class ProjectOffersInitial extends ProjectOffersState {}

class ProjectOffersLoading extends ProjectOffersState {}

class ProjectOffersLoaded extends ProjectOffersState {
  final List<ProjectOfferEntity> offers;
  final List<ProjectOfferEntity> filteredOffers;
  final String searchQuery;
  /// Set dari bidId yang sedang diproses (saving)
  final Set<String> processingBids;

  const ProjectOffersLoaded({
    required this.offers,
    required this.filteredOffers,
    this.searchQuery = '',
    this.processingBids = const {},
  });

  ProjectOffersLoaded copyWith({
    List<ProjectOfferEntity>? offers,
    List<ProjectOfferEntity>? filteredOffers,
    String? searchQuery,
    Set<String>? processingBids,
  }) {
    return ProjectOffersLoaded(
      offers: offers ?? this.offers,
      filteredOffers: filteredOffers ?? this.filteredOffers,
      searchQuery: searchQuery ?? this.searchQuery,
      processingBids: processingBids ?? this.processingBids,
    );
  }

  @override
  List<Object?> get props => [offers, filteredOffers, searchQuery, processingBids];
}

class ProjectOffersError extends ProjectOffersState {
  final String message;

  const ProjectOffersError({required this.message});

  @override
  List<Object?> get props => [message];
}

class ProjectBidAccepted extends ProjectOffersState {
  final String bidId;

  const ProjectBidAccepted({required this.bidId});

  @override
  List<Object?> get props => [bidId];
}

class ChatRoomReady extends ProjectOffersState {
  final String roomId;
  final dynamic roomEntity;

  const ChatRoomReady({required this.roomId, required this.roomEntity});

  @override
  List<Object?> get props => [roomId, roomEntity];
}
