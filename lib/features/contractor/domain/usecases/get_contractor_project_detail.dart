import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/contractor_project_detail_entity.dart';
import '../repositories/contractor_project_detail_repository.dart';

class GetContractorProjectDetailUseCase {
  final ContractorProjectDetailRepository repository;

  GetContractorProjectDetailUseCase(this.repository);

  Future<Either<Failure, ContractorProjectDetailEntity>> call(String id) {
    return repository.getProjectDetail(id);
  }
}
