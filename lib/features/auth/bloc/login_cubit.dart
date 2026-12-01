import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  final AuthRepository _repository;
  LoginCubit(this._repository) : super(const LoginInitial());

  Future<void> login({required String email, required String password}) async {
    emit(const LoginLoading());
    try {
      final challenge = await _repository.login(
        email: email,
        password: password,
      );
      if (challenge.profiles.isEmpty) {
        emit(const LoginFailure(
          'This account has no Admin or Resident access in this app.',
        ));
        return;
      }
      emit(LoginProfilesReady(challenge));
    } on AuthException catch (error) {
      emit(LoginFailure(error.message));
    }
  }

  Future<void> selectProfile({
    required LoginChallenge challenge,
    required AuthProfile profile,
  }) async {
    emit(const LoginLoading());
    try {
      final session = await _repository.selectProfile(
        challenge: challenge,
        profile: profile,
      );
      emit(LoginSuccess(session));
    } on AuthException catch (error) {
      emit(LoginFailure(error.message));
    }
  }

  @override
  Future<void> close() {
    _repository.close();
    return super.close();
  }
}
