import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/architect_project_request_entity.dart';
import '../repositories/architect_project_request_repository.dart';

class GetArchitectProjectRequests {
  final ArchitectProjectRequestRepository repository;

  GetArchitectProjectRequests(this.repository);

  Future<Either<Failure, List<ArchitectProjectRequestEntity>>> execute() async {
    return repository.getArchitectProjectRequests();
  }
}