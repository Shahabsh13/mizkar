import 'package:local_auth/local_auth.dart';

/// قفل بیومتریک.
///
/// قفل باید هر بار که اپ از پس‌زمینه برمی‌گردد دوباره اعمال شود، نه فقط در
/// استارت سرد؛ وگرنه با یک سوئیچ اپ، محتوا بدون تأیید دیده می‌شود.
class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  bool _enabled = false;

  bool get enabled => _enabled;
  set enabled(bool value) => _enabled = value;

  Future<bool> canAuthenticate() async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final biometrics = await _auth.getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'برای ورود به آرشیو من هویت خود را تأیید کنید',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
