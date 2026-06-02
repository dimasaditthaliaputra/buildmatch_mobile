import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/design_request_entity.dart';
import '../repositories/design_request_repository.dart';

class SubmitDesignRequestUseCase {
  final DesignRequestRepository repository;

  SubmitDesignRequestUseCase(this.repository);

  Future<Either<Failure, void>> call(DesignRequestEntity request) async {
    return await repository.submitDesignRequest(request);
  }
}
