import '../entities/project_offer_entity.dart';
import '../repositories/project_offers_repository.dart';

class GetProjectOffersUseCase {
  final ProjectOffersRepository repository;

  GetProjectOffersUseCase(this.repository);

  Future<List<ProjectOfferEntity>> call(String projectId) {
    return repository.getProjectOffers(projectId);
  }
}

class AcceptBidUseCase {
  final ProjectOffersRepository repository;

  AcceptBidUseCase(this.repository);

  Future<void> call({
    required String bidId,
    required String projectId,
    required String professionalId,
    required ProjectOfferRole role,
  }) {
    return repository.acceptBid(
      bidId: bidId,
      projectId: projectId,
      professionalId: professionalId,
      role: role,
    );
  }
}
