import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../../core/error/exceptions.dart';
import '../models/portfolio_model.dart';

abstract class PortfolioRemoteDataSource {
  Future<List<PortfolioModel>> getPortfolios(
    String professionalId, {
    required int limit,
    required int offset,
  });
  Future<PortfolioModel> getPortfolioDetail(String portfolioId);
}

class PortfolioRemoteDataSourceImpl implements PortfolioRemoteDataSource {
  final SupabaseClient client;

  PortfolioRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  bool _isValidUuid(String id) {
    final RegExp uuidRegExp = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return uuidRegExp.hasMatch(id);
  }

  @override
  Future<List<PortfolioModel>> getPortfolios(
    String professionalId, {
    required int limit,
    required int offset,
  }) async {
    // Mock Data Fallback
    if (!_isValidUuid(professionalId)) {
      await Future.delayed(const Duration(milliseconds: 800)); // Simulate network
      return List.generate(
        limit,
        (index) => PortfolioModel(
          id: 'p_${professionalId}_${offset + index}',
          professionalId: professionalId,
          title: 'Proyek Portofolio ${offset + index + 1}',
          description: 'Ini adalah deskripsi panjang untuk proyek portofolio ${offset + index + 1}. Menggabungkan efisiensi ruang dengan estetika menawan yang disesuaikan dengan kebutuhan pengguna.',
          imagePaths: const ['https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?q=80&w=400'],
          createdAt: DateTime.now().subtract(Duration(days: offset + index)),
        ),
      );
    }

    try {
      final response = await client
          .from('portfolios')
          .select()
          .eq('professional_id', professionalId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return (response as List).map((json) => PortfolioModel.fromJson(json)).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<PortfolioModel> getPortfolioDetail(String portfolioId) async {
    if (!_isValidUuid(portfolioId)) {
      await Future.delayed(const Duration(milliseconds: 500));
      return PortfolioModel(
        id: portfolioId,
        professionalId: 'mock_prof_id',
        title: 'Detail Portofolio Lengkap',
        description: 'Ini adalah deskripsi panjang dan lengkap untuk portofolio ini. Portofolio ini dibangun dengan mempertimbangkan fungsionalitas dan keindahan visual. Setiap sudut ruangan didesain secara teliti untuk memberikan pengalaman ruang terbaik.',
        imagePaths: const ['https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?q=80&w=800'],
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      );
    }

    try {
      final response = await client
          .from('portfolios')
          .select()
          .eq('id', portfolioId)
          .single();
      return PortfolioModel.fromJson(response);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }
}
