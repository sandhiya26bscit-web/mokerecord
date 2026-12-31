import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/privacy_settings.dart';
import 'package:rainwater_calculator/screens/guide_screen.dart';
import 'package:rainwater_calculator/screens/privacy_settings_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/privacy_security_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBiometricAuthenticator extends BiometricAuthenticator {
  _FakeBiometricAuthenticator({
    this.available = true,
    this.shouldSucceed = true,
    this.types = const ['Fingerprint', 'Face ID'],
  });

  bool available;
  bool shouldSucceed;
  List<String> types;
  int authenticateCalls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<List<String>> availableBiometrics() async => types;

  @override
  Future<bool> authenticate({required String reason}) async {
    authenticateCalls += 1;
    return shouldSucceed;
  }
}

void main() {
  group('PrivacySettings & PrivacyController unit tests', () {
    test('hashes PIN without storing plaintext and round-trips JSON', () {
      const pin = '2468';
      expect(PrivacySettings.isValidPin(pin), isTrue);
      expect(PrivacySettings.isValidPin('12a'), isFalse);

      final hash = PrivacySettings.hashPin(pin);
      expect(hash, isNot(pin));
      expect(hash.length, 16);

      final settings = PrivacySettings(
        appLockEnabled: true,
        lockMethod: LockMethod.biometricAndPin,
        autoLockTimeout: AutoLockTimeout.oneMinute,
        hideSensitiveBalances: true,
        lockVaultSeparately: true,
        blurOnBackground: true,
        analyticsConsent: false,
        pinHash: hash,
      );

      expect(settings.verifyPin('2468'), isTrue);
      expect(settings.verifyPin('0000'), isFalse);

      final decoded = PrivacySettings.decode(settings.encode());
      expect(decoded.appLockEnabled, isTrue);
      expect(decoded.lockMethod, LockMethod.biometricAndPin);
      expect(decoded.autoLockTimeout, AutoLockTimeout.oneMinute);
      expect(decoded.hideSensitiveBalances, isTrue);
      expect(decoded.lockVaultSeparately, isTrue);
      expect(decoded.blurOnBackground, isTrue);
      expect(decoded.analyticsConsent, isFalse);
      expect(decoded.verifyPin('2468'), isTrue);
    });

    test('persists lock settings, unlocks via biometrics/PIN, and enforces timeout', () async {
      SharedPreferences.setMockInitialValues({});
      final bio = _FakeBiometricAuthenticator(available: true, shouldSucceed: true);
      final controller = PrivacyController(authenticator: bio);

      await controller.enableAppLock(
        pin: '1357',
        timeout: AutoLockTimeout.oneMinute,
      );
      expect(controller.settings.appLockEnabled, isTrue);

      // Fresh controller restores locked state
      final restored = PrivacyController(authenticator: bio);
      await restored.loadSaved();
      expect(restored.isLocked, isTrue);
      expect(restored.biometricsAvailable, isTrue);

      // Wrong PIN fails, right PIN unlocks
      expect(restored.unlockWithPin('9999'), isFalse);
      expect(restored.isLocked, isTrue);
      expect(restored.unlockWithPin('1357'), isTrue);
      expect(restored.isLocked, isFalse);

      // Short background (< 1 min) stays unlocked
      final pausedAt = DateTime(2026, 12, 31, 14, 0, 0);
      restored.onAppLifecycleChanged(AppLifecycleState.paused, now: pausedAt);
      expect(restored.isBackgroundShielded, isTrue);
      restored.onAppLifecycleChanged(
        AppLifecycleState.resumed,
        now: pausedAt.add(const Duration(seconds: 20)),
      );
      expect(restored.isBackgroundShielded, isFalse);
      expect(restored.isLocked, isFalse);

      // Long background (>= 1 min) locks automatically
      restored.onAppLifecycleChanged(AppLifecycleState.paused, now: pausedAt);
      restored.onAppLifecycleChanged(
        AppLifecycleState.resumed,
        now: pausedAt.add(const Duration(minutes: 2)),
      );
      expect(restored.isLocked, isTrue);

      // Biometric unlock works
      expect(await restored.unlockWithBiometrics(), isTrue);
      expect(restored.isLocked, isFalse);
      expect(bio.authenticateCalls, 1);

      await restored.resetAll();
      expect(restored.settings.appLockEnabled, isFalse);
    });
  });

  group('Biometric App Lock & Privacy UI tests', () {
    testWidgets(
      'enables PIN + biometric lock from PrivacySettingsScreen, locks, handles wrong PIN, and unlocks with biometrics',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final bio = _FakeBiometricAuthenticator(
          available: true,
          shouldSucceed: true,
          types: const ['Fingerprint'],
        );

        await tester.pumpWidget(RainWaterApp(biometricAuthenticator: bio));
        await tester.pumpAndSettle();

        // Open Privacy Settings via Dashboard header button
        await tester.tap(find.byKey(const Key('dashboard_privacy_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('privacy_status_card')), findsOneWidget);
        expect(find.textContaining('Fingerprint'), findsOneWidget);

        // Turn on App Lock -> sets 4-digit backup PIN
        await tester.tap(find.byKey(const Key('app_lock_switch')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('setup_pin_dialog')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('setup_pin_field')),
          '4321',
        );
        await tester.enterText(
          find.byKey(const Key('confirm_pin_field')),
          '4321',
        );
        await tester.tap(find.byKey(const Key('save_pin_button')));
        await tester.pumpAndSettle();

        expect(find.textContaining('App Lock Active'), findsOneWidget);

        // Lock app immediately, then scroll down to enable financial figure masking
        final privacyScrollable = find
            .descendant(
              of: find.byType(PrivacySettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('hide_balances_switch')),
          200,
          scrollable: privacyScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('hide_balances_switch')));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('lock_app_now_button')),
          -200,
          scrollable: privacyScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lock_app_now_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);

        // Wrong PIN displays inline error
        await tester.enterText(
          find.byKey(const Key('unlock_pin_field')),
          '0000',
        );
        await tester.tap(find.byKey(const Key('unlock_pin_button')));
        await tester.pumpAndSettle();
        expect(find.text('Incorrect 4-digit PIN'), findsOneWidget);

        // Unlock via Biometrics button
        await tester.tap(find.byKey(const Key('unlock_biometric_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('app_lock_screen')), findsNothing);
        expect(bio.authenticateCalls, 1);

        // Verify masked rent summary when hideSensitiveBalances is on
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rent'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('rent_amount_field')),
          '15000',
        );
        await tester.ensureVisible(
          find.byKey(const Key('rent_calculate_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rent_calculate_button')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('rent_result_card')),
          200,
          scrollable: find
              .descendant(
                of: find.byType(RentCalculatorScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.text('₹••••'), findsWidgets);
      },
    );

    testWidgets(
      'starts locked when persisted appLockEnabled is true and unlocks with PIN; opens from Guide tab',
      (tester) async {
        final saved = PrivacySettings(
          appLockEnabled: true,
          lockMethod: LockMethod.pinOnly,
          pinHash: PrivacySettings.hashPin('7890'),
        );
        SharedPreferences.setMockInitialValues({
          PrivacyStorage.storageKey: saved.encode(),
        });

        await tester.pumpWidget(const RainWaterApp());
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);
        expect(find.byKey(const Key('unlock_biometric_button')), findsNothing);

        await tester.enterText(
          find.byKey(const Key('unlock_pin_field')),
          '7890',
        );
        await tester.tap(find.byKey(const Key('unlock_pin_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('app_lock_screen')), findsNothing);

        // Navigate to Guide tab -> open Privacy Settings
        await tester.tap(find.text('Guide'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('guide_privacy_tile')),
          200,
          scrollable: find
              .descendant(
                of: find.byType(GuideScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('guide_privacy_tile')));
        await tester.pumpAndSettle();

        expect(find.byType(PrivacySettingsScreen), findsOneWidget);
      },
    );
  });
}
