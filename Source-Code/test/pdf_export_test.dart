import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/inspection_report.dart';
import 'package:rainwater_calculator/models/payment_schedule.dart';
import 'package:rainwater_calculator/models/rental_agreement.dart';
import 'package:rainwater_calculator/models/rental_pdf_report.dart';
import 'package:rainwater_calculator/models/repair_record.dart';
import 'package:rainwater_calculator/screens/inspection_reports_screen.dart';
import 'package:rainwater_calculator/screens/pdf_export_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/agreement_storage.dart';
import 'package:rainwater_calculator/services/inspection_storage.dart';
import 'package:rainwater_calculator/services/payment_storage.dart';
import 'package:rainwater_calculator/services/pdf_export_service.dart';
import 'package:rainwater_calculator/services/pdf_writer.dart';
import 'package:rainwater_calculator/services/repair_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 13, 15, 30);

  group('PdfDocumentBuilder', () {
    test('builds valid multi-page PDF 1.4 bytes with ASCII sanitization', () {
      final builder = PdfDocumentBuilder();
      builder.addTitle('Rental Summary');
      builder.addSubtitle('Generated on 2026-12-31');
      builder.addSectionHeader('Records');
      for (var i = 0; i < 60; i++) {
        builder.addLine('Line $i: Rent ₹15000 → Paid');
      }

      final bytes = builder.buildBytes();
      final text = latin1.decode(bytes);

      expect(text.startsWith('%PDF-1.4\n'), isTrue);
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      expect(text, contains('/Count 2'));
      expect(text, contains('Rs. 15000 -> Paid'));
    });
  });

  group('PdfExportService', () {
    test('exports selected rental records to a PDF file and logs history', () async {
      SharedPreferences.setMockInitialValues({});
      await const AgreementStorage().saveAgreements([
        RentalAgreement(
          id: 'a1',
          propertyName: 'Maple Residency 2B',
          monthlyRent: 18000,
          startDate: DateTime(2026, 1, 1),
          expiryDate: DateTime(2027, 1, 15),
        ),
      ]);
      await const PaymentStorage().savePayments([
        PaymentEntry(
          id: 'p1',
          title: 'December Rent',
          amount: 18000,
          dueDate: DateTime(2026, 12, 5),
          isPaid: true,
          paidAt: DateTime(2026, 12, 5),
        ),
      ]);
      await const InspectionStorage().saveReports([
        InspectionReport(
          id: 'i1',
          propertyName: 'Maple Residency 2B',
          type: InspectionType.moveIn,
          inspectedAt: fixedNow,
          items: const [
            InspectionItem(
              id: 'it1',
              room: 'Kitchen',
              severity: DamageSeverity.minor,
              damageNotes: 'Small tile chip',
            ),
          ],
        ),
      ]);
      await const RepairStorage().saveRepairs([
        RepairRecord(
          id: 'r1',
          title: 'Replace tap washer',
          status: RepairStatus.completed,
          cost: 300,
          recordedAt: fixedNow,
          completedAt: fixedNow,
        ),
      ]);

      final tempDir = await Directory.systemTemp.createTemp('pdf_export_test_');
      try {
        const service = PdfExportService();
        final result = await service.exportReport(
          sections: {
            PdfReportSection.agreements,
            PdfReportSection.payments,
            PdfReportSection.inspections,
            PdfReportSection.repairs,
            PdfReportSection.analytics,
          },
          outputDirectory: tempDir,
          clock: fixedNow,
        );

        final file = File(result.savedPath);
        expect(await file.exists(), isTrue);
        final fileText = latin1.decode(await file.readAsBytes());
        expect(fileText.startsWith('%PDF-1.4\n'), isTrue);
        expect(fileText, contains('Maple Residency 2B'));
        expect(fileText, contains('December Rent'));
        expect(fileText, contains('Replace tap washer'));
        expect(result.totalRecords, 5);

        final history = await service.loadHistory();
        expect(history, hasLength(1));
        expect(history.first.fileName, result.fileName);
        expect(history.first.recordCount, 5);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  group('PdfExportScreen', () {
    testWidgets(
      'validates empty selection, exports PDF, previews contents, and manages history',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await const AgreementStorage().saveAgreements([
          RentalAgreement(
            id: 'a1',
            propertyName: 'Oakwood 3A',
            monthlyRent: 16000,
            startDate: DateTime(2026, 1, 1),
            expiryDate: DateTime(2027, 6, 1),
          ),
        ]);

        final writtenFiles = <String, List<int>>{};
        final service = PdfExportService(
          fileWriter: (fileName, bytes, _) async {
            final path = '/mock_exports/$fileName';
            writtenFiles[path] = bytes;
            return path;
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PdfExportScreen(
              service: service,
              clock: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pdf_sections_card')), findsOneWidget);

        // Clear all sections -> shows validation error
        await tester.tap(find.byKey(const Key('pdf_clear_all_button')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('export_pdf_button')));
        await tester.tap(find.byKey(const Key('export_pdf_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('pdf_export_error')), findsOneWidget);

        // Select All and export
        await tester.drag(find.byType(ListView), const Offset(0, 300));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pdf_select_all_button')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('export_pdf_button')));
        await tester.tap(find.byKey(const Key('export_pdf_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('pdf_export_result_card')),
          findsOneWidget,
        );
        expect(find.text('PDF Export Ready'), findsOneWidget);
        expect(writtenFiles.values.single.isNotEmpty, isTrue);

        // Open Preview dialog
        await tester.ensureVisible(find.byKey(const Key('pdf_preview_button')));
        await tester.tap(find.byKey(const Key('pdf_preview_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('pdf_preview_dialog')), findsOneWidget);
        expect(find.textContaining('Oakwood 3A'), findsOneWidget);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        // Delete history entry
        final history = await service.loadHistory();
        expect(history, hasLength(1));
        final historyId = history.first.id;

        await tester.ensureVisible(
          find.byKey(Key('delete_pdf_history_$historyId')),
        );
        await tester.tap(find.byKey(Key('delete_pdf_history_$historyId')));
        await tester.pumpAndSettle();
        expect(await service.loadHistory(), isEmpty);
      },
    );

    testWidgets(
      'opens from dashboard, rent calculator, history, and inspections',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.pumpWidget(const RainWaterApp());
        await tester.pumpAndSettle();

        await tester.drag(
          find.descendant(
            of: find.byType(RainWaterApp),
            matching: find.byType(ListView),
          ).first,
          const Offset(0, -1600),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dashboard_pdf_export_tile')));
        await tester.pumpAndSettle();
        expect(find.text('PDF Export & Reports'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Rent'));
        await tester.pumpAndSettle();
        await tester.drag(
          find.descendant(
            of: find.byType(RentCalculatorScreen),
            matching: find.byType(ListView),
          ),
          const Offset(0, -1800),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pdf_export_entry_card')));
        await tester.pumpAndSettle();
        expect(find.text('PDF Export & Reports'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.text('History'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('history_pdf_export_tile')));
        await tester.pumpAndSettle();
        expect(find.text('PDF Export & Reports'), findsOneWidget);

        await tester.pumpWidget(const MaterialApp(home: InspectionReportsScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('inspections_export_pdf_button')));
        await tester.pumpAndSettle();
        expect(find.text('PDF Export & Reports'), findsOneWidget);
      },
    );
  });
}
