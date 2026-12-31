import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/privacy_settings_screen.dart';
import 'screens/rent_calculator_screen.dart';
import 'services/privacy_security_service.dart';
import 'theme/app_theme.dart';

class RainWaterApp extends StatefulWidget {
  const RainWaterApp({
    super.key,
    this.initialLanguage,
    this.biometricAuthenticator,
  });

  final AppLanguage? initialLanguage;
  final BiometricAuthenticator? biometricAuthenticator;

  @override
  State<RainWaterApp> createState() => _RainWaterAppState();
}

class _RainWaterAppState extends State<RainWaterApp>
    with WidgetsBindingObserver {
  final ThemeMode _themeMode = ThemeMode.system;
  int _selectedIndex = 0;
  late final LanguageController _languageController;
  late final PrivacyController _privacyController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _languageController = LanguageController(
      initialLanguage: widget.initialLanguage ?? AppLanguage.english,
    );
    if (widget.initialLanguage == null) {
      _languageController.loadSaved();
    }
    _privacyController = PrivacyController(
      authenticator:
          widget.biometricAuthenticator ?? const PlatformBiometricAuthenticator(),
    );
    _privacyController.loadSaved();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _privacyController.onAppLifecycleChanged(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _languageController.dispose();
    _privacyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      DashboardScreen(onCalculate: () => setState(() => _selectedIndex = 1)),
      const CalculatorScreen(),
      const RentCalculatorScreen(),
      const HistoryScreen(),
      const GuideScreen(),
    ];

    return AppLanguageScope(
      controller: _languageController,
      child: PrivacyScope(
        controller: _privacyController,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _languageController,
            _privacyController,
          ]),
          builder: (context, _) {
            final strings = _languageController.strings;
            return MaterialApp(
              title: 'RainWater Calculator',
              debugShowCheckedModeBanner: false,
              locale: _languageController.language.locale,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: _themeMode,
              builder: (context, child) {
                return Stack(
                  children: [
                    ?child,
                    if (_privacyController.isLocked)
                      Positioned.fill(
                        child: AppLockOverlay(controller: _privacyController),
                      )
                    else if (_privacyController.isBackgroundShielded)
                      Positioned.fill(
                        child: Material(
                          key: const Key('app_privacy_shield'),
                          color: Theme.of(context).colorScheme.surface,
                          child: const Center(
                            child: Icon(Icons.shield_outlined, size: 56),
                          ),
                        ),
                      ),
                  ],
                );
              },
              home: Scaffold(
                body: IndexedStack(index: _selectedIndex, children: destinations),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.home_outlined),
                      selectedIcon: const Icon(Icons.home),
                      label: strings.navHome,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.calculate_outlined),
                      selectedIcon: const Icon(Icons.calculate),
                      label: strings.navCalculate,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.receipt_long_outlined),
                      selectedIcon: const Icon(Icons.receipt_long),
                      label: strings.navRent,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.history_outlined),
                      selectedIcon: const Icon(Icons.history),
                      label: strings.navHistory,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.menu_book_outlined),
                      selectedIcon: const Icon(Icons.menu_book),
                      label: strings.navGuide,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
