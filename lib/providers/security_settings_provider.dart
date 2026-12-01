import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/biometric_auth_service.dart';

class SecuritySettingsState {
  final bool isBiometricAvailable;
  final bool isBiometricEnabled;
  final bool isRememberEnabled;
  final String? savedEmail;
  final bool hasSavedCredentials;
  final bool isReady;

  const SecuritySettingsState({
    this.isBiometricAvailable = false,
    this.isBiometricEnabled = false,
    this.isRememberEnabled = false,
    this.savedEmail,
    this.hasSavedCredentials = false,
    this.isReady = false,
  });

  SecuritySettingsState copyWith({
    bool? isBiometricAvailable,
    bool? isBiometricEnabled,
    bool? isRememberEnabled,
    String? savedEmail,
    bool clearSavedEmail = false,
    bool? hasSavedCredentials,
    bool? isReady,
  }) {
    return SecuritySettingsState(
      isBiometricAvailable: isBiometricAvailable ?? this.isBiometricAvailable,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isRememberEnabled: isRememberEnabled ?? this.isRememberEnabled,
      savedEmail: clearSavedEmail ? null : (savedEmail ?? this.savedEmail),
      hasSavedCredentials: hasSavedCredentials ?? this.hasSavedCredentials,
      isReady: isReady ?? this.isReady,
    );
  }
}

final securitySettingsProvider =
    NotifierProvider<SecuritySettingsNotifier, SecuritySettingsState>(
      SecuritySettingsNotifier.new,
    );

class SecuritySettingsNotifier extends Notifier<SecuritySettingsState> {
  @override
  SecuritySettingsState build() {
    _init();
    return const SecuritySettingsState();
  }

  Future<void> _init() async {
    final available = await BiometricAuthService.canUseBiometrics();
    final biometricEnabled = await BiometricAuthService.isBiometricEnabled();
    final rememberEnabled = await BiometricAuthService.isRememberEnabled();
    final creds = await BiometricAuthService.getSavedCredentials();

    // No retenemos la contraseña en memoria en el estado global: solo guardamos
    // si existen credenciales cifradas en Android Keystore y el correo.
    state = SecuritySettingsState(
      isBiometricAvailable: available,
      isBiometricEnabled: available && biometricEnabled,
      isRememberEnabled: rememberEnabled,
      savedEmail: creds?['email'],
      hasSavedCredentials: creds != null,
      isReady: true,
    );
  }

  /// Lee las credenciales cifradas desde FlutterSecureStorage únicamente bajo demanda
  /// (por ejemplo, justo después de confirmar la huella dactilar).
  Future<Map<String, String>?> readSavedCredentialsOnDemand() async {
    return BiometricAuthService.getSavedCredentials();
  }

  Future<void> setRememberEnabled(bool enabled) async {
    await BiometricAuthService.setRememberEnabled(enabled);
    if (!enabled) {
      // Si se desactiva recordar credenciales, también se debe apagar la biometría
      await BiometricAuthService.setBiometricEnabled(false);
      state = state.copyWith(
        isRememberEnabled: false,
        isBiometricEnabled: false,
        clearSavedEmail: true,
        hasSavedCredentials: false,
      );
    } else {
      state = state.copyWith(isRememberEnabled: true);
    }
  }

  Future<bool> setBiometricEnabled(bool enabled) async {
    if (enabled) {
      final authenticated = await BiometricAuthService.authenticate();
      if (!authenticated) return false;
      await BiometricAuthService.setBiometricEnabled(true);
      state = state.copyWith(isBiometricEnabled: true);
      return true;
    } else {
      await BiometricAuthService.setBiometricEnabled(false);
      state = state.copyWith(isBiometricEnabled: false);
      return true;
    }
  }

  Future<void> onSuccessfulLogin({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (rememberMe) {
      await BiometricAuthService.saveCredentials(email, password);
      state = state.copyWith(
        isRememberEnabled: true,
        savedEmail: email,
        hasSavedCredentials: true,
      );
    } else {
      await BiometricAuthService.clearCredentials();
      state = state.copyWith(
        isRememberEnabled: false,
        clearSavedEmail: true,
        hasSavedCredentials: false,
      );
    }
  }

  Future<void> onPasswordReset({
    required String email,
    required String newPassword,
  }) async {
    if (state.isRememberEnabled) {
      await BiometricAuthService.saveCredentials(email, newPassword);
      state = state.copyWith(
        savedEmail: email,
        hasSavedCredentials: true,
      );
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    return await BiometricAuthService.authenticate();
  }
}
