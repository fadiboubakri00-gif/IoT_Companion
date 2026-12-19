import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import '../../domain/models/user.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

/// Immutable credential payload passed to [LoginViewModel.loginCommand].
class LoginCredentials {
  const LoginCredentials({required this.email, required this.password});

  final String email;
  final String password;
}

/// ViewModel driving [LoginScreen] (e-mail/password + optional/mandatory MFA).
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({required this._authRepository}) {
    loginCommand = Command1<AuthStatus, LoginCredentials>(_login);
    verifyMfaCommand = Command1<User, String>(_verifyMfa);
    _authRepository.addListener(_onAuthChanged);
  }

  final AuthRepository _authRepository;

  late final Command1<AuthStatus, LoginCredentials> loginCommand;
  late final Command1<User, String> verifyMfaCommand;

  String? _errorMessage;

  bool get isMfaStep => _authRepository.isMfaRequired;
  String? get pendingEmail => _authRepository.pendingEmail;
  String? get errorMessage => _errorMessage;
  bool get isBusy => loginCommand.running || verifyMfaCommand.running;

  Future<Result<AuthStatus>> _login(LoginCredentials credentials) async {
    _errorMessage = null;
    notifyListeners();

    final result = await _authRepository.login(
      email: credentials.email,
      password: credentials.password,
    );

    if (result case Error<AuthStatus>(:final error)) {
      _errorMessage = error.toString();
      notifyListeners();
    }
    return result;
  }

  Future<Result<User>> _verifyMfa(String code) async {
    _errorMessage = null;
    notifyListeners();

    final result = await _authRepository.verifyMfa(code: code);

    if (result case Error<User>(:final error)) {
      _errorMessage = error.toString();
      notifyListeners();
    }
    return result;
  }

  /// Clears any visible error banner message.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    loginCommand.clearResult();
    verifyMfaCommand.clearResult();
    notifyListeners();
  }

  /// Returns from the MFA step back to the credentials form.
  void cancelMfa() {
    _errorMessage = null;
    loginCommand.clearResult();
    verifyMfaCommand.clearResult();
    _authRepository.cancelMfa();
    notifyListeners();
  }

  void _onAuthChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _authRepository.removeListener(_onAuthChanged);
    loginCommand.dispose();
    verifyMfaCommand.dispose();
    super.dispose();
  }
}
