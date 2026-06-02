import 'package:equatable/equatable.dart';
import '../../domain/entities/profile_entity.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class SubmitProfileEvent extends ProfileEvent {
  final ProfileEntity profile;
  final String email;
  final String password;

  const SubmitProfileEvent({
    required this.profile,
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [profile, email, password];
}
