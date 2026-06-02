import 'package:dartz/dartz.dart';
import '../../../../../core/error/failures.dart';
import '../entities/design_request_entity.dart';

abstract class DesignRequestRepository {
  Future<Either<Failure, void>> submitDesignRequest(DesignRequestEntity request);
}
