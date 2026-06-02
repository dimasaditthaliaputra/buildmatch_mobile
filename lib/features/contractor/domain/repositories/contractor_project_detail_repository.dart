import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/contractor_project_detail_entity.dart';

abstract class ContractorProjectDetailRepository {
  Future<Either<Failure, ContractorProjectDetailEntity>> getProjectDetail(String id);
}
