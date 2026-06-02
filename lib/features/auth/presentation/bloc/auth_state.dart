import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthSuccess extends AuthState {
  final UserEntity user;

  const AuthSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthRegisterSuccess extends AuthState {
  final UserEntity user;

  const AuthRegisterSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthRegisterTemporarySuccess extends AuthState {
  final String email;
  final String password;
  final String name;

  const AuthRegisterTemporarySuccess({
    required this.email,
    required this.password,
    required this.name,
  });

  @override
  List<Object?> get props => [email, password, name];
}

/// Diemit saat register via Google SSO berhasil (tidak perlu OTP).
class AuthGoogleRegisterSuccess extends AuthState {
  final UserEntity user;

  const AuthGoogleRegisterSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthLoggedOut extends AuthState {}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}
