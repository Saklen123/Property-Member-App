import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/auth_repository.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  final AuthRepository _repository;
  LoginCubit(this._repository) : super(const LoginInitial());

  Future<void> login({
    required String emailOrId,
    required String password,
  }) async {
    emit(const LoginLoading());
    try {
      final ok = await _repository.login(
        emailOrId: emailOrId,
        password: password,
      );
      if (ok) {
        emit(const LoginSuccess());
      } else {
        emit(const LoginFailure('Invalid credentials. Please try again.'));
      }
    } catch (_) {
      emit(const LoginFailure('Something went wrong. Please try again.'));
    }
  }
}
