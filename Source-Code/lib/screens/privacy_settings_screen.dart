import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/privacy_settings.dart';
import '../services/privacy_security_service.dart';
import '../services/reading_history_storage.dart';
import 'backup_restore_screen.dart';

class AppLockOverlay extends StatefulWidget {
  const AppLockOverlay({
    super.key,
    required this.controller,
  });

  final PrivacyController controller;

  @override
  State<AppLockOverlay> createState() => _AppLockOverlayState();
}

class _AppLockOverlayState extends State<AppLockOverlay> {
  final _pinController = TextEditingController();
  String? _errorText;
  bool _authenticating = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _unlockBiometric() async {
    setState(() {
      _authenticating = true;
      _errorText = null;
    });
    final ok = await widget.controller.unlockWithBiometrics();
    if (!mounted) return;
    setState(() {
      _authenticating = false;
      if (!ok) {
        _errorText = 'Biometric authentication unavailable or failed. Use your 4-digit PIN.';
      }
    });
  }

  void _unlockPin() {
    final pin = _pinController.text.trim();
    if (widget.controller.unlockWithPin(pin)) {
      _pinController.clear();
      setState(() => _errorText = null);
    } else {
      setState(() => _errorText = 'Incorrect 4-digit PIN');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final settings = widget.controller.settings;
    final allowBiometric = settings.lockMethod != LockMethod.pinOnly;
    final allowPin =
        settings.hasPinConfigured && settings.lockMethod != LockMethod.biometricOnly;

    return Overlay(
      initialEntries: [
        OverlayEntry(
          builder: (context) => Material(
            key: const Key('app_lock_screen'),
            color: colors.surface,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 48,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'App Locked',
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Authenticate with biometrics or your 4-digit PIN to view your rental records.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (allowBiometric) ...[
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                key: const Key('unlock_biometric_button'),
                                onPressed:
                                    _authenticating ? null : _unlockBiometric,
                                icon: const Icon(Icons.fingerprint),
                                label: Text(
                                  _authenticating
                                      ? 'Verifying...'
                                      : 'Unlock with Biometrics',
                                ),
                              ),
                            ],
                            if (allowPin) ...[
                              const SizedBox(height: 16),
                              TextField(
                                key: const Key('unlock_pin_field'),
                                controller: _pinController,
                                keyboardType: TextInputType.number,
                                obscureText: true,
                                maxLength: 4,
                                decoration: const InputDecoration(
                                  labelText: '4-digit PIN',
                                  border: OutlineInputBorder(),
                                  counterText: '',
                                ),
                                onSubmitted: (_) => _unlockPin(),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                key: const Key('unlock_pin_button'),
                                onPressed: _unlockPin,
                                icon: const Icon(Icons.pin_outlined),
                                label: const Text('Unlock with PIN'),
                              ),
                            ],
                            if (_errorText != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _errorText!,
                                key: const Key('lock_error_text'),
                                style: TextStyle(
                                  color: colors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({
    super.key,
    this.controller,
  });

  final PrivacyController? controller;

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  PrivacyController? _localController;

  PrivacyController get _activeController =>
      widget.controller ??
      PrivacyScope.maybeOf(context) ??
      (_localController ??= PrivacyController()..loadSaved());

  @override
  void dispose() {
    _localController?.dispose();
    super.dispose();
  }

  Future<String?> _showPinSetupDialog({String title = 'Set 4-digit PIN'}) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _PinSetupDialog(title: title),
    );
  }

  Future<void> _toggleAppLock(bool enabled) async {
    final controller = _activeController;
    if (enabled) {
      if (!controller.settings.hasPinConfigured) {
        final pin = await _showPinSetupDialog();
        if (pin == null) return;
        await controller.enableAppLock(pin: pin);
      } else {
        await controller.updateSettings(
          controller.settings.copyWith(appLockEnabled: true),
        );
      }
    } else {
      await controller.disableAppLock();
    }
  }

  Future<void> _changePin() async {
    final pin = await _showPinSetupDialog(title: 'Update 4-digit PIN');
    if (pin == null) return;
    await _activeController.updatePin(pin);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Backup PIN updated')),
    );
  }

  Future<void> _clearReadingHistory() async {
    await const ReadingHistoryStorage().clearHistory();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reading history cleared')),
    );
  }

  Future<void> _resetPrivacy() async {
    await _activeController.resetAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Privacy settings reset to defaults')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _activeController;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.privacySecurityTitle),
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final settings = controller.settings;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Card(
                  key: const Key('privacy_status_card'),
                  color: settings.appLockEnabled
                      ? colors.primaryContainer
                      : colors.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              settings.appLockEnabled
                                  ? Icons.verified_user_outlined
                                  : Icons.shield_outlined,
                              color: settings.appLockEnabled
                                  ? colors.onPrimaryContainer
                                  : colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                settings.appLockEnabled
                                    ? 'App Lock Active (${settings.lockMethod.label})'
                                    : 'App Lock Disabled',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: settings.appLockEnabled
                                      ? colors.onPrimaryContainer
                                      : colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          controller.biometricsAvailable
                              ? 'Biometrics ready: ${controller.biometricTypes.isEmpty ? "Device sensor available" : controller.biometricTypes.join(", ")}'
                              : 'Biometric hardware not detected on this device; 4-digit PIN backup is supported.',
                          key: const Key('biometric_availability_text'),
                          style: textTheme.bodySmall?.copyWith(
                            color: settings.appLockEnabled
                                ? colors.onPrimaryContainer
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Biometric & PIN Lock',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        key: const Key('app_lock_switch'),
                        secondary: const Icon(Icons.fingerprint),
                        title: const Text('Enable App Lock'),
                        subtitle: const Text(
                          'Require biometrics or PIN before viewing rental records',
                        ),
                        value: settings.appLockEnabled,
                        onChanged: _toggleAppLock,
                      ),
                      if (settings.appLockEnabled) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: DropdownButtonFormField<LockMethod>(
                            key: const Key('lock_method_dropdown'),
                            initialValue: settings.lockMethod,
                            decoration: const InputDecoration(
                              labelText: 'Unlock method',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              for (final method in LockMethod.values)
                                DropdownMenuItem(
                                  value: method,
                                  child: Text(method.label),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                controller.updateSettings(
                                  settings.copyWith(lockMethod: value),
                                );
                              }
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: DropdownButtonFormField<AutoLockTimeout>(
                            key: const Key('auto_lock_dropdown'),
                            initialValue: settings.autoLockTimeout,
                            decoration: const InputDecoration(
                              labelText: 'Auto-lock timeout',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              for (final timeout in AutoLockTimeout.values)
                                DropdownMenuItem(
                                  value: timeout,
                                  child: Text(timeout.label),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                controller.updateSettings(
                                  settings.copyWith(autoLockTimeout: value),
                                );
                              }
                            },
                          ),
                        ),
                        ListTile(
                          key: const Key('change_pin_tile'),
                          leading: const Icon(Icons.pin_outlined),
                          title: const Text('Change backup 4-digit PIN'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _changePin,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: FilledButton.icon(
                            key: const Key('lock_app_now_button'),
                            onPressed: controller.lockApp,
                            icon: const Icon(Icons.lock),
                            label: const Text('Lock App Now'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Privacy Controls',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        key: const Key('hide_balances_switch'),
                        secondary: const Icon(Icons.visibility_off_outlined),
                        title: const Text('Mask sensitive financial figures'),
                        subtitle: const Text(
                          'Hide rent totals, advance, and fees when glancing at summaries',
                        ),
                        value: settings.hideSensitiveBalances,
                        onChanged: (value) => controller.updateSettings(
                          settings.copyWith(hideSensitiveBalances: value),
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        key: const Key('blur_background_switch'),
                        secondary: const Icon(Icons.security_outlined),
                        title: const Text('Privacy shield on app switch'),
                        subtitle: const Text(
                          'Hide rental screens in recent-apps switcher when backgrounded',
                        ),
                        value: settings.blurOnBackground,
                        onChanged: (value) => controller.updateSettings(
                          settings.copyWith(blurOnBackground: value),
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        key: const Key('vault_lock_switch'),
                        secondary: const Icon(Icons.folder_off_outlined),
                        title: const Text('Protect Document Vault separately'),
                        subtitle: const Text(
                          'Require verification before opening stored agreements and IDs',
                        ),
                        value: settings.lockVaultSeparately,
                        onChanged: (value) => controller.updateSettings(
                          settings.copyWith(lockVaultSeparately: value),
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        key: const Key('analytics_consent_switch'),
                        secondary: const Icon(Icons.insights_outlined),
                        title: const Text('Local activity recommendations'),
                        subtitle: const Text(
                          'Use local reading & repair signals to personalize guides',
                        ),
                        value: settings.analyticsConsent,
                        onChanged: (value) => controller.updateSettings(
                          settings.copyWith(analyticsConsent: value),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        key: const Key('privacy_clear_history_button'),
                        leading: const Icon(Icons.cleaning_services_outlined),
                        title: const Text('Clear reading history'),
                        subtitle: const Text(
                          'Remove all recently viewed topics and reading logs',
                        ),
                        onTap: _clearReadingHistory,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('privacy_backup_tile'),
                        leading: const Icon(Icons.backup_outlined),
                        title: Text(strings.backupRestoreTitle),
                        subtitle: Text(strings.backupRestoreSubtitle),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const BackupRestoreScreen(),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const Key('privacy_reset_button'),
                        leading: Icon(Icons.restore, color: colors.error),
                        title: const Text('Reset privacy & lock settings'),
                        onTap: _resetPrivacy,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PinSetupDialog extends StatefulWidget {
  const _PinSetupDialog({required this.title});

  final String title;

  @override
  State<_PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends State<_PinSetupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_pinController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('setup_pin_dialog'),
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('setup_pin_field'),
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Enter 4-digit PIN',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  PrivacySettings.isValidPin(v ?? '') ? null : 'Enter 4 digits',
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('confirm_pin_field'),
              controller: _confirmController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Confirm 4-digit PIN',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v ?? '').trim() == _pinController.text.trim()
                  ? null
                  : 'PINs do not match',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save_pin_button'),
          onPressed: _save,
          child: const Text('Save PIN'),
        ),
      ],
    );
  }
}
