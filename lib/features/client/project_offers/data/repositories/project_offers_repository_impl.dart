import '../../domain/entities/project_offer_entity.dart';
import '../../domain/repositories/project_offers_repository.dart';
import '../datasources/project_offers_remote_data_source.dart';

class ProjectOffersRepositoryImpl implements ProjectOffersRepository {
  final ProjectOffersRemoteDataSource remoteDataSource;

  ProjectOffersRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<ProjectOfferEntity>> getProjectOffers(String projectId) {
    return remoteDataSource.getProjectOffers(projectId);
  }

  @override
  Future<void> acceptBid({
    required String bidId,
    required String projectId,
    required String professionalId,
    required ProjectOfferRole role,
  }) {
    return remoteDataSource.acceptBid(
      bidId: bidId,
      projectId: projectId,
      professionalId: professionalId,
      role: role,
    );
  }
}
