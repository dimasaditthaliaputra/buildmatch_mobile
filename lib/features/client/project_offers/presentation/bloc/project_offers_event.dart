import 'package:equatable/equatable.dart';

abstract class ProjectOffersEvent extends Equatable {
  const ProjectOffersEvent();

  @override
  List<Object?> get props => [];
}

class LoadProjectOffers extends ProjectOffersEvent {
  final String projectId;

  const LoadProjectOffers({required this.projectId});

  @override
  List<Object?> get props => [projectId];
}

class RefreshProjectOffers extends ProjectOffersEvent {
  final String projectId;

  const RefreshProjectOffers({required this.projectId});

  @override
  List<Object?> get props => [projectId];
}

class SearchProjectOffers extends ProjectOffersEvent {
  final String query;

  const SearchProjectOffers({required this.query});

  @override
  List<Object?> get props => [query];
}

class AcceptProjectBid extends ProjectOffersEvent {
  final String bidId;
  final String projectId;

  const AcceptProjectBid({required this.bidId, required this.projectId});

  @override
  List<Object?> get props => [bidId, projectId];
}

class CreateOrGetChatRoomEvent extends ProjectOffersEvent {
  final String clientId;
  final String professionalId;
  final String projectId;

  const CreateOrGetChatRoomEvent({
    required this.clientId,
    required this.professionalId,
    required this.projectId,
  });

  @override
  List<Object?> get props => [clientId, professionalId, projectId];
}
