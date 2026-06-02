import 'package:equatable/equatable.dart';

abstract class DesignRequestState extends Equatable {
  const DesignRequestState();
  
  @override
  List<Object?> get props => [];
}

class DesignRequestInitial extends DesignRequestState {}

class DesignRequestLoading extends DesignRequestState {}

class DesignRequestSuccess extends DesignRequestState {}

class DesignRequestFailure extends DesignRequestState {
  final String message;

  const DesignRequestFailure(this.message);

  @override
  List<Object?> get props => [message];
}
