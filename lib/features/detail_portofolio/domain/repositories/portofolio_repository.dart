import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/portofolio_entity.dart';

abstract class PortofolioRepository {
  Future<Either<Failure, List<PortofolioEntity>>> getPortofolios(String professionalId);
  Future<Either<Failure, PortofolioEntity?>> getLatestPortofolio(String professionalId);
  Future<Either<Failure, String>> getUserRole(String userId);
  Future<Either<Failure, PortofolioEntity>> tambahPortofolio({
    required String judul,
    required String deskripsi,
    required List<String> imagePaths,
    required String professionalId,
  });

  Future<Either<Failure, PortofolioEntity>> editPortofolio({
    required String id,
    required String judul,
    required String deskripsi,
    required List<String> imagePaths,
  });

  Future<Either<Failure, void>> hapusPortofolio(String id);
}
