import 'package:buildmatch_mobile/features/client/project_offers/domain/entities/project_offer_entity.dart';

import '../models/project_offer_model.dart';

abstract class ProjectOfferLocalDataSource {
  Future<List<ProjectOfferModel>> getProjectOffers(String projectId);
}

class ProjectOfferLocalDataSourceImpl implements ProjectOfferLocalDataSource {
  @override
  Future<List<ProjectOfferModel>> getProjectOffers(String projectId) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));

    // Dummy data matching the provided UI
    final allOffers = const [
      ProjectOfferModel(
        id: '1',
        name: 'Fiza Rahmatus Sholika',
        avatarUrl: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?q=80&w=400',
        role: ProjectOfferRole.architect,
        rating: 4.9,
        reviewsCount: 150,
        price: 20000000, // Rp 20 Juta
        estimatedDays: 15,
        message: 'Kami telah mempelajari rancangan desain Anda dengan saksama. Dengan pengalaman lebih dari 12 tahun di konstruksi residensial modern, ...',
      ),
      ProjectOfferModel(
        id: '2',
        name: 'UrbanCore Construction',
        avatarUrl: 'https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=400',
        role: ProjectOfferRole.contractor,
        rating: 4.9,
        reviewsCount: 150,
        price: 10000000, // Rp 10 Juta
        estimatedDays: 15,
        message: 'Berdasarkan BQ yang dilampirkan, kami menawarkan struktur baja ringan yang dapat mempercepat proses pembangunan serta ...',
      ),
    ];

    // Filter berdasarkan jenis proyek:
    // - pen_001 & proj_002: Tipe proyek ARSITEK (Hanya menampilkan Arsitek)
    // - pen_002 & proj_001 & proj_003: Tipe proyek KONTRAKTOR (Hanya menampilkan Kontraktor)
    if (projectId == 'pen_001' || projectId == 'proj_002') {
      return allOffers.where((offer) => offer.role == ProjectOfferRole.architect).toList();
    } else if (projectId == 'pen_002' || projectId == 'proj_001' || projectId == 'proj_003') {
      return allOffers.where((offer) => offer.role == ProjectOfferRole.contractor).toList();
    }

    return allOffers;
  }
}
