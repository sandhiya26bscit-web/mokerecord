import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/privacy_settings.dart';

abstract class BiometricAuthenticator {
  const BiometricAuthenticator();

  Future<bool> isAvailable();
  Future<List<String>> availableBiometrics();
  Future<bool> authenticate({required String reason});
}

class PlatformBiometricAuthenticator extends BiometricAuthenticator {
  const PlatformBiometricAuthenticator();

  static const _channel = MethodChannel('rainwater_calculator/biometrics');

  @override
  Future<bool> isAvailable() async {
    try {
      final result = await _channel.invokeMethod<bool>('isAvailable');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<List<String>> availableBiometrics() async {
    try {
      final result =
          await _channel.invokeListMethod<String>('availableBiometrics');
      return result ?? const [];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'authenticate',
        <String, Object?>{'reason': reason},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

class PrivacyStorage {
  const PrivacyStorage();

  static const storageKey = 'privacy_security_settings_v1';

  Future<PrivacySettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const PrivacySettings();
    try {
      return PrivacySettings.decode(raw);
    } on FormatException {
      return const PrivacySettings();
    } on TypeError {
      return const PrivacySettings();
    }
  }

  Future<void> saveSettings(PrivacySettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, settings.encode());
  }

  Future<void> resetSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}

class PrivacyController extends ChangeNotifier {
  PrivacyController({
    this.storage = const PrivacyStorage(),
    this.authenticator = const PlatformBiometricAuthenticator(),
    PrivacySettings initialSettings = const PrivacySettings(),
  }) : _settings = initialSettings {
    _isLocked = initialSettings.appLockEnabled;
  }

  final PrivacyStorage storage;
  final BiometricAuthenticator authenticator;

  PrivacySettings _settings;
  bool _isLocked = false;
  bool _isBackgroundShielded = false;
  bool _biometricsAvailable = false;
  List<String> _biometricTypes = const [];
  DateTime? _backgroundedAt;

  PrivacySettings get settings => _settings;
  bool get isLocked => _isLocked;
  bool get isBackgroundShielded => _isBackgroundShielded;
  bool get biometricsAvailable => _biometricsAvailable;
  List<String> get biometricTypes => _biometricTypes;

  Future<void> loadSaved() async {
    final loaded = await storage.loadSettings();
    _settings = loaded;
    _isLocked = loaded.appLockEnabled;
    notifyListeners();
    final bioAvailable = await authenticator.isAvailable();
    final bioTypes = bioAvailable
        ? await authenticator.availableBiometrics()
        : const <String>[];
    _biometricsAvailable = bioAvailable;
    _biometricTypes = bioTypes;
    notifyListeners();
  }

  Future<void> refreshBiometricAvailability() async {
    _biometricsAvailable = await authenticator.isAvailable();
    _biometricTypes = _biometricsAvailable
        ? await authenticator.availableBiometrics()
        : const <String>[];
    notifyListeners();
  }

  Future<void> updateSettings(PrivacySettings next) async {
    _settings = next;
    if (!next.appLockEnabled) {
      _isLocked = false;
      _isBackgroundShielded = false;
    }
    await storage.saveSettings(next);
    notifyListeners();
  }

  Future<void> enableAppLock({
    required String pin,
    LockMethod? lockMethod,
    AutoLockTimeout? timeout,
  }) async {
    final resolvedMethod = lockMethod ??
        (_biometricsAvailable
            ? LockMethod.biometricAndPin
            : LockMethod.pinOnly);
    await updateSettings(
      _settings.copyWith(
        appLockEnabled: true,
        lockMethod: resolvedMethod,
        autoLockTimeout: timeout ?? _settings.autoLockTimeout,
        pinHash: PrivacySettings.hashPin(pin),
      ),
    );
  }

  Future<void> disableAppLock() async {
    await updateSettings(_settings.copyWith(appLockEnabled: false));
  }

  Future<void> updatePin(String newPin) async {
    await updateSettings(
      _settings.copyWith(pinHash: PrivacySettings.hashPin(newPin)),
    );
  }

  void lockApp() {
    if (!_settings.appLockEnabled) return;
    _isLocked = true;
    notifyListeners();
  }

  void onAppLifecycleChanged(AppLifecycleState state, {DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_settings.appLockEnabled && _settings.blurOnBackground) {
        _isBackgroundShielded = true;
      }
      _backgroundedAt ??= timestamp;
      notifyListeners();
    } else if (state == AppLifecycleState.resumed) {
      _isBackgroundShielded = false;
      final pausedAt = _backgroundedAt;
      _backgroundedAt = null;
      final timeoutDuration = _settings.autoLockTimeout.duration;
      if (_settings.appLockEnabled &&
          timeoutDuration != null &&
          pausedAt != null &&
          timestamp.difference(pausedAt) >= timeoutDuration) {
        _isLocked = true;
      }
      notifyListeners();
    }
  }

  Future<bool> unlockWithBiometrics({
    String reason = 'Authenticate to unlock your rental records',
  }) async {
    final available = await authenticator.isAvailable();
    if (!available) return false;
    final ok = await authenticator.authenticate(reason: reason);
    if (ok) {
      _isLocked = false;
      _isBackgroundShielded = false;
      notifyListeners();
    }
    return ok;
  }

  bool unlockWithPin(String pin) {
    if (!_settings.verifyPin(pin)) {
      return false;
    }
    _isLocked = false;
    _isBackgroundShielded = false;
    notifyListeners();
    return true;
  }

  Future<void> resetAll() async {
    await storage.resetSettings();
    _settings = const PrivacySettings();
    _isLocked = false;
    _isBackgroundShielded = false;
    notifyListeners();
  }
}

class PrivacyScope extends InheritedNotifier<PrivacyController> {
  const PrivacyScope({
    super.key,
    required PrivacyController controller,
    required super.child,
  }) : super(notifier: controller);

  static PrivacyController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<PrivacyScope>()
        ?.notifier;
  }

  static PrivacyController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No PrivacyScope found in context');
    return controller!;
  }
}
