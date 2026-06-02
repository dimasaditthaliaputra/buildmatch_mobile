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

class AcceptMitraBid extends MitraProfileEvent {
  final String bidId;
  final String projectId;
  final String professionalId;
  final String role;

  const AcceptMitraBid({
    required this.bidId,
    required this.projectId,
    required this.professionalId,
    required this.role,
  });

  @override
  List<Object?> get props => [bidId, projectId, professionalId, role];
}
