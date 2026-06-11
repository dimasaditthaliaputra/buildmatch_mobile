import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../../core/error/exceptions.dart';
import '../models/professional_model.dart';
import '../models/portfolio_model.dart';
import '../models/mitra_review_model.dart';

abstract class MitraProfileRemoteDataSource {
  Future<ProfessionalModel> getProfessionalDetail(String professionalId);
  Future<List<PortfolioModel>> getPortfolios(String professionalId);
  Future<List<MitraReviewModel>> getReviews(String professionalId);
}

class MitraProfileRemoteDataSourceImpl implements MitraProfileRemoteDataSource {
  final SupabaseClient client;

  MitraProfileRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  bool _isValidUuid(String id) {
    final RegExp uuidRegExp = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return uuidRegExp.hasMatch(id);
  }

  @override
  Future<ProfessionalModel> getProfessionalDetail(String professionalId) async {
    if (!_isValidUuid(professionalId)) {
      // Mock data for Fiza Rahmatus Sholika (Arsitek)
      if (professionalId == '1') {
        return const ProfessionalModel(
          id: '1',
          userId: 'user_1',
          name: 'Fiza Rahmatus Sholika',
          role: 'Arsitek',
          avatarUrl: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?q=80&w=400',
          rating: 4.9,
          completedProjects: 150,
          experienceYears: 12,
          location: 'Jakarta Selatan',
          bio: 'Spesialis dalam desain residensial modern kontemporer yang menggabungkan efisiensi ruang dengan estetika tropis. Lulusan arsitektur terkemuka dengan visi menciptakan hunian yang bernapas dan fungsional untuk keluarga masa kini.',
        );
      }
      // Mock data for UrbanCore Construction (Kontraktor)
      return const ProfessionalModel(
        id: '2',
        userId: 'user_2',
        name: 'UrbanCore Construction',
        role: 'Kontraktor',
        avatarUrl: 'https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=400',
        rating: 4.9,
        completedProjects: 150,
        experienceYears: 12,
        location: 'Jakarta Pusat',
        bio: 'Berfokus pada layanan konstruksi hunian modern kontemporer dengan standar mutu tinggi, kami mengedepankan efisiensi, ketepatan waktu, serta kualitas pengerjaan. Dengan tenaga ahli berpengalaman, kami berkomitmen menghadirkan bangunan yang kuat, aman, dan fungsional, selaras dengan kebutuhan gaya hidup modern.',
      );
    }

    try {
      var profResponse = await client
          .from('professional_profiles')
          .select('''
            id,
            bio,
            years_of_experience,
            total_completed_projects,
            specialization,
            users!professional_profiles_id_fkey (
              id,
              full_name,
              avatar_url,
              address,
              role_id
            )
          ''')
          .eq('id', professionalId)
          .maybeSingle();

      Map<String, dynamic> userMap = {};
      
      // Fallback if the professional profile record doesn't exist yet, but the user does.
      if (profResponse == null) {
        final userResponse = await client
            .from('users')
            .select('id, full_name, avatar_url, address, role_id')
            .eq('id', professionalId)
            .maybeSingle();
            
        if (userResponse == null) {
          throw ServerException('Mitra tidak ditemukan');
        }
        userMap = userResponse;
        profResponse = {};
      } else {
        userMap = profResponse['users'] as Map<String, dynamic>? ?? {};
      }

      double rating = 0.0;
      try {
        final statsResponse = await client
            .from('user_rating_stats')
            .select('average_rating')
            .eq('reviewee_id', professionalId)
            .maybeSingle();

        if (statsResponse != null) {
          rating = (statsResponse['average_rating'] as num?)?.toDouble() ?? 0.0;
        }
      } catch (_) {}

      final roleId = userMap['role_id'] as int? ?? 4;
      final roleText = roleId == 3 ? 'Arsitek' : 'Kontraktor';

      final mappedJson = {
        'id': professionalId,
        'user_id': userMap['id'] ?? professionalId,
        'name': userMap['full_name'] ?? 'Pengguna',
        'role': roleText,
        'avatar_url': userMap['avatar_url'],
        'rating': rating,
        'completed_projects': profResponse['total_completed_projects'] ?? 0,
        'experience_years': profResponse['years_of_experience'] ?? 0,
        'location': userMap['address'] ?? 'Tidak ada lokasi',
        'bio': profResponse['bio'] ?? 'Belum ada bio',
      };

      return ProfessionalModel.fromJson(mappedJson);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<PortfolioModel>> getPortfolios(String professionalId) async {
    if (!_isValidUuid(professionalId)) {
      if (professionalId == '1') {
        return [
          PortfolioModel(
            id: 'p1_1',
            professionalId: '1',
            title: 'Modern Tropical House',
            description: 'Rumah modern kontemporer tropis di Jakarta Selatan.',
            imagePaths: const ['https://images.unsplash.com/photo-1512917774080-9991f1c4c750?q=80&w=400'],
            createdAt: DateTime.now(),
          ),
          PortfolioModel(
            id: 'p1_2',
            professionalId: '1',
            title: 'Minimalist Apartment',
            description: 'Desain interior apartemen mewah minimalis.',
            imagePaths: const ['https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?q=80&w=400'],
            createdAt: DateTime.now(),
          ),
          PortfolioModel(
            id: 'p1_3',
            professionalId: '1',
            title: 'Cozy Living Room',
            description: 'Ruang tamu yang hangat dengan pencahayaan alami.',
            imagePaths: const ['https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?q=80&w=400'],
            createdAt: DateTime.now(),
          ),
          PortfolioModel(
            id: 'p1_4',
            professionalId: '1',
            title: 'Contemporary Kitchen',
            description: 'Dapur modern dengan cabinet custom.',
            imagePaths: const ['https://images.unsplash.com/photo-1556911220-e15b29be8c8f?q=80&w=400'],
            createdAt: DateTime.now(),
          ),
          PortfolioModel(
            id: 'p1_5',
            professionalId: '1',
            title: 'Tropical Garden Pool',
            description: 'Area kolam renang dengan penataan lanskap tropis.',
            imagePaths: const ['https://images.unsplash.com/photo-1576013551627-0cc20b96c2a7?q=80&w=400'],
            createdAt: DateTime.now(),
          ),
          PortfolioModel(
            id: 'p1_6',
            professionalId: '1',
            title: 'Modern Exterior View',
            description: 'Fasad luar rumah modern 2 lantai.',
            imagePaths: const ['https://images.unsplash.com/photo-1600585154340-be6161a56a0c?q=80&w=400'],
            createdAt: DateTime.now(),
          ),
        ];
      }
      return [
        PortfolioModel(
          id: 'p2_1',
          professionalId: '2',
          title: 'Steel Structure Building',
          description: 'Pembangunan gedung komersial rangka baja.',
          imagePaths: const ['https://images.unsplash.com/photo-1504307651254-35680f356dfd?q=80&w=400'],
          createdAt: DateTime.now(),
        ),
        PortfolioModel(
          id: 'p2_2',
          professionalId: '2',
          title: 'Residential Construction',
          description: 'Proyek pembangunan perumahan real estate.',
          imagePaths: const ['https://images.unsplash.com/photo-1581094288338-2314dddb7ecc?q=80&w=400'],
          createdAt: DateTime.now(),
        ),
        PortfolioModel(
          id: 'p2_3',
          professionalId: '2',
          title: 'Concrete Foundation',
          description: 'Pengerjaan pondasi beton bertulang berkekuatan tinggi.',
          imagePaths: const ['https://images.unsplash.com/photo-1590069261209-f8e9b8642343?q=80&w=400'],
          createdAt: DateTime.now(),
        ),
        PortfolioModel(
          id: 'p2_4',
          professionalId: '2',
          title: 'Modern Facade Work',
          description: 'Finishing fasad eksterior menggunakan material premium.',
          imagePaths: const ['https://images.unsplash.com/photo-1600585154526-990dced4db0d?q=80&w=400'],
          createdAt: DateTime.now(),
        ),
        PortfolioModel(
          id: 'p2_5',
          professionalId: '2',
          title: 'Interior Renovation',
          description: 'Pekerjaan structural fit-out interior kantor.',
          imagePaths: const ['https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?q=80&w=400'],
          createdAt: DateTime.now(),
        ),
        PortfolioModel(
          id: 'p2_6',
          professionalId: '2',
          title: 'Villa Construction',
          description: 'Pembangunan unit villa mewah di kawasan pegunungan.',
          imagePaths: const ['https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?q=80&w=400'],
          createdAt: DateTime.now(),
        ),
      ];
    }

    try {
      final response = await client
          .from('portfolios')
          .select()
          .eq('professional_id', professionalId)
          .order('created_at', ascending: false);
      return (response as List).map((json) => PortfolioModel.fromJson(json)).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<MitraReviewModel>> getReviews(String professionalId) async {
    if (!_isValidUuid(professionalId)) {
      if (professionalId == '1') {
        return const [
          MitraReviewModel(
            id: 'r1_1',
            reviewerName: 'Maya Permata',
            reviewerAvatar: 'https://ui-avatars.com/api/?name=Maya+Permata&background=random',
            rating: 5.0,
            text: 'Fiza benar-benar mengerti apa yang kami butuhkan. Rumah kami sekarang terasa jauh lebih luas meski di lahan yang terbatas.',
          ),
          MitraReviewModel(
            id: 'r1_2',
            reviewerName: 'Budi Santoso',
            reviewerAvatar: 'https://ui-avatars.com/api/?name=Budi+Santoso&background=random',
            rating: 5.0,
            text: 'Sangat profesional dan detail dalam pengerjaan blueprint. Rekomendasi utama untuk arsitek modern.',
          ),
        ];
      }
      return const [
        MitraReviewModel(
          id: 'r2_1',
          reviewerName: 'Adrian Nugraha',
          reviewerAvatar: 'https://ui-avatars.com/api/?name=Adrian+Nugraha&background=random',
          rating: 5.0,
          text: 'UrbanCore bekerja dengan cepat dan sangat rapi. Struktur bangunan kokoh dan sesuai dengan kesepakatan awal.',
        ),
        MitraReviewModel(
          id: 'r2_2',
          reviewerName: 'Siti Rahma',
          reviewerAvatar: 'https://ui-avatars.com/api/?name=Siti+Rahma&background=random',
          rating: 5.0,
          text: 'Komunikasi mereka sangat transparan mengenai biaya dan perkembangan harian. Sangat puas bekerja bersama mereka.',
        ),
      ];
    }

    try {
      final response = await client
          .from('reviews')
          .select()
          .eq('professional_id', professionalId)
          .order('created_at', ascending: false)
          .limit(10);
      return (response as List).map((json) => MitraReviewModel.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }
}
