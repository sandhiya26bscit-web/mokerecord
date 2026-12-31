import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/l10n/app_localizations.dart';
import 'package:rainwater_calculator/models/data_backup.dart';
import 'package:rainwater_calculator/models/privacy_settings.dart';
import 'package:rainwater_calculator/models/rental_agreement.dart';
import 'package:rainwater_calculator/screens/backup_restore_screen.dart';
import 'package:rainwater_calculator/services/agreement_storage.dart';
import 'package:rainwater_calculator/services/data_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DataBackupService & AppDataBackup unit tests', () {
    test('creates complete backup across rental records, library, and preferences', () async {
      final agreementsRaw = RentalAgreement.encodeList([
        RentalAgreement(
          id: 'agr_1',
          propertyName: 'Greenview Flat',
          contactName: 'Ramesh',
          startDate: DateTime(2026, 1, 1),
          expiryDate: DateTime(2027, 1, 1),
          monthlyRent: 18000,
        ),
      ]);
      SharedPreferences.setMockInitialValues({
        AgreementStorage.storageKey: agreementsRaw,
        'rental_library_bookmarks_v1': ['faq_deposit_refund', 'guide_move_in'],
        'learning_focus_topics_v1': ['depositsAndRent'],
        LanguageStorage.storageKey: 'ta',
        'privacy_security_settings_v1':
            const PrivacySettings(hideSensitiveBalances: true).encode(),
      });

      const service = DataBackupService();
      final result = await service.createBackup(
        includePreferences: true,
        now: DateTime(2026, 12, 31, 15, 0),
      );

      expect(result.summary.activeModules, 5);
      expect(result.summary.totalItems, 6); // 1 agreement + 2 bookmarks + 1 topic + 1 lang + 1 privacy
      expect(result.backup.entries.keys, contains('rental_agreements_v1'));
      expect(result.backup.entries.keys, contains('rental_library_bookmarks_v1'));
      expect(result.backup.entries.keys, contains('app_language_v1'));

      // JSON envelope round-trip
      final decoded = AppDataBackup.decodeJson(result.backup.encodeJson());
      expect(decoded.schemaVersion, AppDataBackup.currentSchemaVersion);
      expect(decoded.entries['app_language_v1'], 'ta');

      // Log recorded
      final logs = await service.loadHistory();
      expect(logs, hasLength(1));
      expect(logs.first.action, 'backup');
    });

    test('restores in replace mode and merge mode cleanly without duplicating IDs', () async {
      final backupAgreements = RentalAgreement.encodeList([
        RentalAgreement(
          id: 'agr_1',
          propertyName: 'From Backup 1',
          contactName: 'Landlord A',
          startDate: DateTime(2026, 1, 1),
          expiryDate: DateTime(2027, 1, 1),
          monthlyRent: 15000,
        ),
        RentalAgreement(
          id: 'agr_2',
          propertyName: 'From Backup 2',
          contactName: 'Landlord B',
          startDate: DateTime(2026, 2, 1),
          expiryDate: DateTime(2027, 2, 1),
          monthlyRent: 16000,
        ),
      ]);
      final backup = AppDataBackup(
        schemaVersion: 1,
        appName: AppDataBackup.expectedAppName,
        createdAt: DateTime(2026, 12, 31, 12, 0),
        entries: {
          'rental_agreements_v1': backupAgreements,
          'rental_library_bookmarks_v1': ['faq_deposit_refund'],
          'app_language_v1': 'hi',
        },
      );

      // Existing local workspace has agr_1 + agr_local + bookmark guide_move_in + unrelated complaint
      final localAgreements = RentalAgreement.encodeList([
        RentalAgreement(
          id: 'agr_1',
          propertyName: 'From Backup 1',
          contactName: 'Landlord A',
          startDate: DateTime(2026, 1, 1),
          expiryDate: DateTime(2027, 1, 1),
          monthlyRent: 15000,
        ),
        RentalAgreement(
          id: 'agr_local',
          propertyName: 'Local Only Flat',
          contactName: 'Local Owner',
          startDate: DateTime(2026, 3, 1),
          expiryDate: DateTime(2027, 3, 1),
          monthlyRent: 14000,
        ),
      ]);

      SharedPreferences.setMockInitialValues({
        AgreementStorage.storageKey: localAgreements,
        'rental_library_bookmarks_v1': ['guide_move_in'],
        'complaint_tickets_v1': jsonEncode([
          {'id': 'cmp_local', 'title': 'Existing complaint'}
        ]),
      });

      const service = DataBackupService();

      // Merge mode preserves agr_local, adds agr_2 without duplicating agr_1, unions bookmarks, keeps complaint_tickets_v1
      final mergeReport = await service.restoreBackup(
        backup,
        mode: RestoreMode.merge,
        restorePreferences: true,
      );
      expect(mergeReport.restoredModules, 3);

      final mergedAgreements = await const AgreementStorage().loadAgreements();
      expect(mergedAgreements.map((a) => a.id), containsAll(['agr_1', 'agr_local', 'agr_2']));
      expect(mergedAgreements, hasLength(3));

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('rental_library_bookmarks_v1'),
        containsAll(['guide_move_in', 'faq_deposit_refund']),
      );
      expect(prefs.getString('complaint_tickets_v1'), isNotNull);
      expect(prefs.getString('app_language_v1'), 'hi');

      // Replace mode removes keys omitted from backup and overwrites lists
      await service.restoreBackup(
        backup,
        mode: RestoreMode.replace,
        restorePreferences: true,
      );
      final replacedAgreements = await const AgreementStorage().loadAgreements();
      expect(replacedAgreements.map((a) => a.id), ['agr_1', 'agr_2']);
      expect(prefs.getString('complaint_tickets_v1'), isNull);
    });

    test('exports and imports JSON backup file and rejects invalid JSON', () async {
      SharedPreferences.setMockInitialValues({
        'rental_library_bookmarks_v1': ['faq_lock_in'],
      });
      final tempDir = await Directory.systemTemp.createTemp('rw_backup_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      const service = DataBackupService();
      final result = await service.createBackup(
        writeToFile: true,
        outputDirectory: tempDir,
        now: DateTime(2026, 12, 31, 14, 50, 0),
      );
      expect(result.exportedFilePath, isNotNull);
      expect(File(result.exportedFilePath!).existsSync(), isTrue);

      final imported = await service.importBackupFromFile(result.exportedFilePath!);
      expect(
        imported.entries['rental_library_bookmarks_v1'],
        ['faq_lock_in'],
      );

      expect(
        () => AppDataBackup.decodeJson('not-valid-json'),
        throwsFormatException,
      );
      expect(
        () => AppDataBackup.decodeJson('{"schemaVersion": 0}'),
        throwsFormatException,
      );
    });
  });

  group('BackupRestoreScreen UI tests', () {
    testWidgets('creates snapshot, exports file, rejects bad JSON, restores data & live language',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        LanguageStorage.storageKey: 'ta',
        'rental_library_bookmarks_v1': ['faq_deposit_refund'],
      });
      final writtenFiles = <String, String>{};
      final service = DataBackupService(
        fileWriter: (fileName, content, _) async {
          final path = '/mock_backups/$fileName';
          writtenFiles[path] = content;
          return path;
        },
        fileReader: (path) async {
          final content = writtenFiles[path];
          if (content == null) {
            throw const FormatException('Backup file not found.');
          }
          return content;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BackupRestoreScreen(
            service: service,
            clock: () => DateTime(2026, 12, 31, 14, 50),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backup_summary_card')), findsOneWidget);

      // Export JSON backup file
      await tester.tap(find.byKey(const Key('export_backup_file_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backup_json_preview')), findsOneWidget);
      expect(find.byKey(const Key('backup_exported_path_text')), findsOneWidget);
      expect(writtenFiles, hasLength(1));

      final backupScrollable = find
          .descendant(
            of: find.byType(BackupRestoreScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      // Put exported snapshot into restore field
      await tester.scrollUntilVisible(
        find.byKey(const Key('load_snapshot_into_restore_button')),
        150,
        scrollable: backupScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('load_snapshot_into_restore_button')),
      );
      await tester.pumpAndSettle();

      // Clear local data first so we prove restore brings it back
      await service.clearAllAppData(includePreferences: true);
      final afterClear = await service.inspectCurrentData();
      expect(afterClear.totalItems, 0);

      // Restore from pasted JSON
      await tester.scrollUntilVisible(
        find.byKey(const Key('restore_backup_button')),
        200,
        scrollable: backupScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('restore_backup_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('restore_result_banner')),
        150,
        scrollable: backupScrollable,
      );
      expect(find.byKey(const Key('restore_result_banner')), findsOneWidget);
      final afterRestore = await service.inspectCurrentData();
      expect(afterRestore.totalItems, 2);

      // Invalid JSON triggers error banner
      await tester.scrollUntilVisible(
        find.byKey(const Key('restore_json_field')),
        -200,
        scrollable: backupScrollable,
      );
      await tester.enterText(
        find.byKey(const Key('restore_json_field')),
        '{broken',
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('restore_backup_button')),
        200,
        scrollable: backupScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('restore_backup_button')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('backup_error_banner')),
        150,
        scrollable: backupScrollable,
      );
      expect(find.byKey(const Key('backup_error_banner')), findsOneWidget);
    });

    testWidgets('opens from History tab', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('history_backup_tile')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backup_summary_card')), findsOneWidget);
    });
  });
}
