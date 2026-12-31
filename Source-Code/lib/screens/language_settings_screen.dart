import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class LanguageSettingsScreen extends StatelessWidget {
  const LanguageSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final controller = AppLanguageScope.maybeOf(context);
    final currentLanguage = controller?.language ?? AppLanguage.english;
    final strings = AppStrings.forLanguage(currentLanguage);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.languageTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.chooseLanguageHint,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${strings.previewSampleLabel}: ${strings.navRent} · ${strings.rentCalculatorTitle} · ${strings.pdfExportTitle}',
                      key: const Key('language_live_preview'),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (final lang in AppLanguage.values) ...[
              Card(
                key: Key('language_option_${lang.code}'),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: lang == currentLanguage
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                    foregroundColor: lang == currentLanguage
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    child: Text(
                      lang.code.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  title: Text(
                    lang.nativeName,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(lang.englishName),
                  trailing: Icon(
                    lang == currentLanguage
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: lang == currentLanguage
                        ? colors.primary
                        : colors.outline,
                  ),
                  onTap: () => controller?.setLanguage(lang),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
