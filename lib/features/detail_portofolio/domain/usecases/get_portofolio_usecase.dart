import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/portofolio_entity.dart';
import '../repositories/portofolio_repository.dart';

class GetPortofoliosUsecase {
  final PortofolioRepository repository;

  const GetPortofoliosUsecase(this.repository);

  Future<Either<Failure, List<PortofolioEntity>>> call(String professionalId) {
    return repository.getPortofolios(professionalId);
  }
}

class GetLatestPortofolioUsecase {
  final PortofolioRepository repository;

  const GetLatestPortofolioUsecase(this.repository);

  Future<Either<Failure, PortofolioEntity?>> call(String professionalId) {
    return repository.getLatestPortofolio(professionalId);
  }
}

class GetUserRoleUsecase {
  final PortofolioRepository repository;

  const GetUserRoleUsecase(this.repository);

  Future<Either<Failure, String>> call(String userId) {
    return repository.getUserRole(userId);
  }
}

class TambahPortofolioUsecase {
  final PortofolioRepository repository;

  const TambahPortofolioUsecase(this.repository);

  Future<Either<Failure, PortofolioEntity>> call(
    TambahPortofolioParams params,
  ) {
    return repository.tambahPortofolio(
      judul: params.judul,
      deskripsi: params.deskripsi,
      imagePaths: params.imagePaths,
      professionalId: params.professionalId,
    );
  }
}

class TambahPortofolioParams {
  final String judul;
  final String deskripsi;
  final List<String> imagePaths;
  final String professionalId;

  const TambahPortofolioParams({
    required this.judul,
    required this.deskripsi,
    required this.imagePaths,
    required this.professionalId,
  });
}

class EditPortofolioUsecase {
  final PortofolioRepository repository;

  const EditPortofolioUsecase(this.repository);

  Future<Either<Failure, PortofolioEntity>> call(
    EditPortofolioParams params,
  ) {
    return repository.editPortofolio(
      id: params.id,
      judul: params.judul,
      deskripsi: params.deskripsi,
      imagePaths: params.imagePaths,
    );
  }
}

class EditPortofolioParams {
  final String id;
  final String judul;
  final String deskripsi;
  final List<String> imagePaths;

  const EditPortofolioParams({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.imagePaths,
  });
}

class HapusPortofolioUsecase {
  final PortofolioRepository repository;

  const HapusPortofolioUsecase(this.repository);

  Future<Either<Failure, void>> call(String id) {
    return repository.hapusPortofolio(id);
  }
}
