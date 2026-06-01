import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/portofolio_entity.dart';

abstract class PortofolioRepository {
  /// Mendapatkan daftar semua portofolio milik profesional tertentu
  Future<Either<Failure, List<PortofolioEntity>>> getPortofolios(String professionalId);

  /// Mendapatkan data portofolio terakhir milik profesional tertentu
  Future<Either<Failure, PortofolioEntity?>> getLatestPortofolio(String professionalId);

  /// Mendapatkan role pengguna (arsitek/kontraktor)
  Future<Either<Failure, String>> getUserRole(String userId);

  /// Menambahkan portofolio baru ke Supabase
  Future<Either<Failure, PortofolioEntity>> tambahPortofolio({
    required String judul,
    required String deskripsi,
    required List<String> imagePaths,
    required String professionalId,
  });

  /// Mengedit data portofolio yang sudah ada di Supabase
  Future<Either<Failure, PortofolioEntity>> editPortofolio({
    required String id,
    required String judul,
    required String deskripsi,
    required List<String> imagePaths,
  });

  /// Menghapus portofolio dari Supabase
  Future<Either<Failure, void>> hapusPortofolio(String id);
}
