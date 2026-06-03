import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/architect_project_request_entity.dart';

abstract class ArchitectProjectRequestRepository {
  Future<Either<Failure, List<ArchitectProjectRequestEntity>>> getArchitectProjectRequests();
}