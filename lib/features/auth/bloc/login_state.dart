import 'package:equatable/equatable.dart';
import '../data/auth_models.dart';

abstract class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

class LoginInitial extends LoginState {
  const LoginInitial();
}

class LoginLoading extends LoginState {
  const LoginLoading();
}

class LoginProfilesReady extends LoginState {
  final LoginChallenge challenge;

  const LoginProfilesReady(this.challenge);

  @override
  List<Object?> get props => [challenge];
}

class LoginSuccess extends LoginState {
  final AuthSession session;

  const LoginSuccess(this.session);

  @override
  List<Object?> get props => [session];
}

class LoginFailure extends LoginState {
  final String message;
  const LoginFailure(this.message);

  @override
  List<Object?> get props => [message];
}
