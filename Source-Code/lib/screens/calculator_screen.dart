import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.rainwaterCalculatorTitle)),
      body: Center(child: Text(strings.calculatorLabel)),
    );
  }
}
