import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/contractor_project_request_entity.dart';

abstract class ContractorProjectRequestRepository {
  Future<Either<Failure, List<ContractorProjectRequestEntity>>> getContractorProjectRequests();
}