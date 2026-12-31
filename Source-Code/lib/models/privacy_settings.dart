import 'dart:convert';

enum LockMethod {
  biometricAndPin('Biometric + PIN backup'),
  biometricOnly('Biometric only'),
  pinOnly('PIN only');

  const LockMethod(this.label);

  final String label;

  static LockMethod fromName(String? value) {
    return LockMethod.values.firstWhere(
      (m) => m.name == value,
      orElse: () => LockMethod.biometricAndPin,
    );
  }
}

enum AutoLockTimeout {
  immediate('Immediately', Duration.zero),
  oneMinute('After 1 minute', Duration(minutes: 1)),
  fiveMinutes('After 5 minutes', Duration(minutes: 5)),
  never('Manual only', null);

  const AutoLockTimeout(this.label, this.duration);

  final String label;
  final Duration? duration;

  static AutoLockTimeout fromName(String? value) {
    return AutoLockTimeout.values.firstWhere(
      (t) => t.name == value,
      orElse: () => AutoLockTimeout.immediate,
    );
  }
}

class PrivacySettings {
  const PrivacySettings({
    this.appLockEnabled = false,
    this.lockMethod = LockMethod.biometricAndPin,
    this.autoLockTimeout = AutoLockTimeout.immediate,
    this.hideSensitiveBalances = false,
    this.lockVaultSeparately = false,
    this.blurOnBackground = true,
    this.analyticsConsent = true,
    this.pinHash,
  });

  final bool appLockEnabled;
  final LockMethod lockMethod;
  final AutoLockTimeout autoLockTimeout;
  final bool hideSensitiveBalances;
  final bool lockVaultSeparately;
  final bool blurOnBackground;
  final bool analyticsConsent;
  final String? pinHash;

  bool get hasPinConfigured => pinHash != null && pinHash!.isNotEmpty;

  bool verifyPin(String pin) =>
      hasPinConfigured && hashPin(pin.trim()) == pinHash;

  static String hashPin(String pin) {
    final normalized = 'rw_pin_v1:${pin.trim()}';
    // Deterministic 128-bit iterated FNV-1a mix (no external crypto package).
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (var round = 0; round < 64; round++) {
      for (final unit in normalized.codeUnits) {
        h1 ^= unit + round;
        h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
        h2 ^= (unit ^ (h1 >> 8)) + round * 31;
        h2 = (h2 * 0x85ebca6b) & 0xFFFFFFFF;
      }
    }
    return h1.toRadixString(16).padLeft(8, '0') +
        h2.toRadixString(16).padLeft(8, '0');
  }

  static bool isValidPin(String pin) => RegExp(r'^\d{4}$').hasMatch(pin.trim());

  PrivacySettings copyWith({
    bool? appLockEnabled,
    LockMethod? lockMethod,
    AutoLockTimeout? autoLockTimeout,
    bool? hideSensitiveBalances,
    bool? lockVaultSeparately,
    bool? blurOnBackground,
    bool? analyticsConsent,
    String? pinHash,
    bool clearPinHash = false,
  }) {
    return PrivacySettings(
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      lockMethod: lockMethod ?? this.lockMethod,
      autoLockTimeout: autoLockTimeout ?? this.autoLockTimeout,
      hideSensitiveBalances:
          hideSensitiveBalances ?? this.hideSensitiveBalances,
      lockVaultSeparately: lockVaultSeparately ?? this.lockVaultSeparately,
      blurOnBackground: blurOnBackground ?? this.blurOnBackground,
      analyticsConsent: analyticsConsent ?? this.analyticsConsent,
      pinHash: clearPinHash ? null : (pinHash ?? this.pinHash),
    );
  }

  Map<String, dynamic> toJson() => {
        'appLockEnabled': appLockEnabled,
        'lockMethod': lockMethod.name,
        'autoLockTimeout': autoLockTimeout.name,
        'hideSensitiveBalances': hideSensitiveBalances,
        'lockVaultSeparately': lockVaultSeparately,
        'blurOnBackground': blurOnBackground,
        'analyticsConsent': analyticsConsent,
        'pinHash': pinHash,
      };

  factory PrivacySettings.fromJson(Map<String, dynamic> json) {
    return PrivacySettings(
      appLockEnabled: (json['appLockEnabled'] as bool?) ?? false,
      lockMethod: LockMethod.fromName(json['lockMethod'] as String?),
      autoLockTimeout:
          AutoLockTimeout.fromName(json['autoLockTimeout'] as String?),
      hideSensitiveBalances:
          (json['hideSensitiveBalances'] as bool?) ?? false,
      lockVaultSeparately: (json['lockVaultSeparately'] as bool?) ?? false,
      blurOnBackground: (json['blurOnBackground'] as bool?) ?? true,
      analyticsConsent: (json['analyticsConsent'] as bool?) ?? true,
      pinHash: json['pinHash'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  static PrivacySettings decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return const PrivacySettings();
    }
    return PrivacySettings.fromJson(decoded);
  }
}
