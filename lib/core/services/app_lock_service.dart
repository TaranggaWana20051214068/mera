import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

class AppLockService {
  AppLockService._();
  static final AppLockService instance = AppLockService._();

  final _auth = LocalAuthentication();

  Future<bool> isSupported() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported || canCheck;
    } catch (e) {
      debugPrint('AppLockService.isSupported gagal: $e');
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Verifikasi identitas untuk membuka Mera',
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (e) {
      debugPrint('AppLockService.authenticate gagal: $e');
      return false;
    }
  }
}
