import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

enum RoofMaterial {
  metal('Metal Roof', 0.90),
  concrete('Concrete / Terrace', 0.80),
  tiled('Clay / Tile', 0.75);

  const RoofMaterial(this.label, this.runoffCoefficient);

  final String label;
  final double runoffCoefficient;
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _areaController = TextEditingController(text: '100');
  final _rainfallController = TextEditingController(text: '900');

  RoofMaterial _material = RoofMaterial.concrete;
  double? _annualLiters = 100 * 900 * 0.80;

  @override
  void dispose() {
    _areaController.dispose();
    _rainfallController.dispose();
    super.dispose();
  }

  void _calculate() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final area = double.parse(_areaController.text.trim());
    final rainfall = double.parse(_rainfallController.text.trim());
    setState(() {
      _annualLiters = area * rainfall * _material.runoffCoefficient;
    });
  }

  String? _validatePositiveNumber(String? value, String label) {
    final parsed = double.tryParse((value ?? '').trim());
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid $label';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(context);
    final liters = _annualLiters;
    final recommendedTankLiters = liters == null ? null : (liters / 6).round();

    return Scaffold(
      appBar: AppBar(title: Text(strings.rainwaterCalculatorTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        strings.calculatorLabel,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('rainwater_area_field'),
                        controller: _areaController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.roofAreaLabel,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            _validatePositiveNumber(v, 'catchment area'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('rainwater_rainfall_field'),
                        controller: _rainfallController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.annualRainfallLabel,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            _validatePositiveNumber(v, 'rainfall'),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<RoofMaterial>(
                        key: const Key('rainwater_material_dropdown'),
                        initialValue: _material,
                        decoration: InputDecoration(
                          labelText: strings.roofSurfaceLabel,
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          for (final item in RoofMaterial.values)
                            DropdownMenuItem(
                              value: item,
                              child: Text(
                                '${item.label} (${(item.runoffCoefficient * 100).round()}% efficiency)',
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _material = value);
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        key: const Key('rainwater_calculate_button'),
                        onPressed: _calculate,
                        icon: const Icon(Icons.water_drop_outlined),
                        label: Text(strings.calculatePotentialLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (liters != null && recommendedTankLiters != null) ...[
              const SizedBox(height: 16),
              Card(
                key: const Key('rainwater_result_card'),
                color: colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.estimatedCollectionLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${liters.round()} L / year',
                        style: textTheme.headlineSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Suggested storage tank: ~$recommendedTankLiters L',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
