import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/portofolio_entity.dart';
import '../../domain/repositories/portofolio_repository.dart';
import '../datasources/portofolio_remote_data_source.dart';
import '../models/portofolio_model.dart';

class PortofolioRepositoryImpl implements PortofolioRepository {
  final PortofolioRemoteDataSource remoteDataSource;

  const PortofolioRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<PortofolioEntity>>> getPortofolios(String professionalId) async {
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
