import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../models/auth_models.dart';
import '../services/auth_service.dart';

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = const AuthState(status: AuthStatus.authenticating);
    try {
      final session = await ref
          .read(authServiceProvider)
          .login(email: email, password: password);
      ref.read(inMemoryAccessTokenProvider.notifier).state = session.accessToken;
      state = AuthState(
        status: AuthStatus.authenticated,
        accessToken: session.accessToken,
        user: session.user,
      );
      return true;
    } catch (err) {
      ref.read(inMemoryAccessTokenProvider.notifier).state = null;
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: err is AppException ? err.message : err.toString(),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(authServiceProvider).logout();
    ref.read(inMemoryAccessTokenProvider.notifier).state = null;
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
