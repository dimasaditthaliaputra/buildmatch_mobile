import 'package:equatable/equatable.dart';

abstract class MitraProfileEvent extends Equatable {
  const MitraProfileEvent();
  
  @override
  List<Object?> get props => [];
}

class LoadMitraProfileDetail extends MitraProfileEvent {
  final String professionalId;

  const LoadMitraProfileDetail(this.professionalId);

  @override
  List<Object?> get props => [professionalId];
}
