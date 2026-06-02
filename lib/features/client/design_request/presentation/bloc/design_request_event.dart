import 'package:equatable/equatable.dart';
import '../../domain/entities/design_request_entity.dart';

abstract class DesignRequestEvent extends Equatable {
  const DesignRequestEvent();

  @override
  List<Object?> get props => [];
}

class SubmitDesignRequestEvent extends DesignRequestEvent {
  final DesignRequestEntity request;

  const SubmitDesignRequestEvent(this.request);

  @override
  List<Object?> get props => [request];
}
