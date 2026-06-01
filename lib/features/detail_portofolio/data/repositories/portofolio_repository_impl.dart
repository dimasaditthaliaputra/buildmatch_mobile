import 'package:dartz/dartz.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../config/injection_container.dart';
import 'package:buildmatch_mobile/features/setting/data/datasources/setting_remote_data_source.dart';
import '../../domain/entities/portofolio_entity.dart';
import '../../domain/repositories/portofolio_repository.dart';
import '../datasources/portofolio_remote_data_source.dart';
import '../models/portofolio_model.dart';

class PortofolioRepositoryImpl implements PortofolioRepository {
  final PortofolioRemoteDataSource remoteDataSource;

  // Memori lokal statis untuk menyimpan data simulasi portofolio saat offline/slicing
  static final List<PortofolioEntity> _mockPortfolios = [];

  const PortofolioRepositoryImpl({required this.remoteDataSource});

  /// Mendeteksi apakah aplikasi sedang berjalan dalam mode slicing/offline tanpa login
  bool _useMockMode() {
    final currentUser = Supabase.instance.client.auth.currentUser;
    return currentUser == null;
  }

  @override
  Future<Either<Failure, List<PortofolioEntity>>> getPortofolios(String professionalId) async {
    if (_useMockMode()) {
      return Right(List<PortofolioEntity>.from(_mockPortfolios));
    }

    try {
      final result = await remoteDataSource.getPortofolios(professionalId);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PortofolioEntity?>> getLatestPortofolio(String professionalId) async {
    if (_useMockMode()) {
      return Right(_mockPortfolios.isNotEmpty ? _mockPortfolios.first : null);
    }

    try {
      final result = await remoteDataSource.getLatestPortofolio(professionalId);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> getUserRole(String userId) async {
    if (_useMockMode()) {
      try {
        // Mengambil role dari profil pengaturan mock (Budi Santoso - arsitek/kontraktor)
        final settingDs = sl<SettingRemoteDataSource>();
        final profile = await settingDs.getUserProfile();
        return Right(profile.roleName ?? 'arsitek');
      } catch (_) {
        return const Right('arsitek');
      }
    }

    try {
      final role = await remoteDataSource.getUserRole(userId);
      return Right(role);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PortofolioEntity>> tambahPortofolio({
    required String judul,
    required String deskripsi,
    required List<String> imagePaths,
    required String professionalId,
  }) async {
    if (_useMockMode()) {
      final newPortfolio = PortofolioModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        judul: judul,
        deskripsi: deskripsi,
        imagePaths: imagePaths,
        createdAt: DateTime.now(),
      );
      _mockPortfolios.insert(0, newPortfolio);
      return Right(newPortfolio);
    }

    try {
      final uploadedUrls = await remoteDataSource.uploadImages(imagePaths);
      final newModel = PortofolioModel(
        id: '',
        judul: judul,
        deskripsi: deskripsi,
        imagePaths: uploadedUrls,
        createdAt: DateTime.now(),
      );

      final result = await remoteDataSource.createPortofolio(newModel, professionalId);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PortofolioEntity>> editPortofolio({
    required String id,
    required String judul,
    required String deskripsi,
    required List<String> imagePaths,
  }) async {
    if (_useMockMode()) {
      final index = _mockPortfolios.indexWhere((p) => p.id == id);
      final updatedPortfolio = PortofolioModel(
        id: id,
        judul: judul,
        deskripsi: deskripsi,
        imagePaths: imagePaths,
        createdAt: DateTime.now(),
      );
      if (index != -1) {
        _mockPortfolios[index] = updatedPortfolio;
      }
      return Right(updatedPortfolio);
    }

    try {
      final uploadedUrls = await remoteDataSource.uploadImages(imagePaths);

      final updatedModel = PortofolioModel(
        id: id,
        judul: judul,
        deskripsi: deskripsi,
        imagePaths: uploadedUrls,
        createdAt: DateTime.now(),
      );

      final result = await remoteDataSource.updatePortofolio(id, updatedModel);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> hapusPortofolio(String id) async {
    if (_useMockMode()) {
      _mockPortfolios.removeWhere((p) => p.id == id);
      return const Right(null);
    }

    try {
      await remoteDataSource.deletePortofolio(id);
      return const Right(null);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
