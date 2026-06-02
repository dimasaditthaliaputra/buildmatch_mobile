import '../entities/project_offer_entity.dart';

abstract class ProjectOffersRepository {
  /// Mengambil semua penawaran untuk project tertentu dari Supabase
  Future<List<ProjectOfferEntity>> getProjectOffers(String projectId);

  /// Menerima penawaran: update status bid jadi 'accepted' dan set contractor/architect_id di project
  Future<void> acceptBid({
    required String bidId,
    required String projectId,
    required String professionalId,
    required ProjectOfferRole role,
  });
}
