import 'dart:io';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense_analytics.dart';
import '../models/rental_agreement.dart';
import '../models/rental_pdf_report.dart';
import 'agreement_storage.dart';
import 'budget_storage.dart';
import 'complaint_storage.dart';
import 'expense_storage.dart';
import 'inspection_storage.dart';
import 'payment_storage.dart';
import 'pdf_writer.dart';
import 'repair_storage.dart';
import 'utility_storage.dart';
import 'vault_storage.dart';

typedef PdfFileWriter = Future<String> Function(
  String fileName,
  Uint8List bytes,
  Directory? outputDirectory,
);

class PdfExportService {
  const PdfExportService({
    this.agreementStorage = const AgreementStorage(),
    this.paymentStorage = const PaymentStorage(),
    this.utilityStorage = const UtilityStorage(),
    this.expenseStorage = const ExpenseStorage(),
    this.inspectionStorage = const InspectionStorage(),
    this.repairStorage = const RepairStorage(),
    this.complaintStorage = const ComplaintStorage(),
    this.vaultStorage = const VaultStorage(),
    this.budgetStorage = const BudgetStorage(),
    this.fileWriter,
  });

  static const historyStorageKey = 'pdf_export_history_v1';

  final AgreementStorage agreementStorage;
  final PaymentStorage paymentStorage;
  final UtilityStorage utilityStorage;
  final ExpenseStorage expenseStorage;
  final InspectionStorage inspectionStorage;
  final RepairStorage repairStorage;
  final ComplaintStorage complaintStorage;
  final VaultStorage vaultStorage;
  final BudgetStorage budgetStorage;
  final PdfFileWriter? fileWriter;

  Future<List<PdfExportHistoryItem>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(historyStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return PdfExportHistoryItem.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveHistory(List<PdfExportHistoryItem> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      historyStorageKey,
      PdfExportHistoryItem.encodeList(history),
    );
  }

  Future<PdfExportResult> exportReport({
    required Set<PdfReportSection> sections,
    Directory? outputDirectory,
    DateTime? clock,
  }) async {
    final now = clock ?? DateTime.now();
    final pdf = PdfDocumentBuilder();
    final previewLines = <String>[];
    final sectionCounts = <PdfReportSection, int>{};

    void addHeading(String title) {
      pdf.addSectionHeader(title);
      previewLines.add('== $title ==');
    }

    void addEntry(String text) {
      pdf.addLine(text);
      previewLines.add(text);
    }

    pdf.addTitle('Rental Records & Reports Summary');
    pdf.addSubtitle('Generated on ${formatIsoDate(now)}');

    if (sections.contains(PdfReportSection.agreements)) {
      final agreements = await agreementStorage.loadAgreements();
      sectionCounts[PdfReportSection.agreements] = agreements.length;
      addHeading('Agreements & Alerts (${agreements.length})');
      if (agreements.isEmpty) {
        addEntry('No rental agreements recorded.');
      } else {
        for (final a in agreements) {
          addEntry(
            '${a.propertyName} | Rent: Rs. ${a.monthlyRent.toStringAsFixed(0)}/mo | '
            '${formatIsoDate(a.startDate)} -> ${formatIsoDate(a.expiryDate)} | ${a.alertLabel(from: now)}',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.payments)) {
      final payments = await paymentStorage.loadPayments();
      sectionCounts[PdfReportSection.payments] = payments.length;
      addHeading('Payment Calendar (${payments.length})');
      if (payments.isEmpty) {
        addEntry('No scheduled payments recorded.');
      } else {
        for (final p in payments) {
          addEntry(
            '${p.title} (${p.category.label}) | Rs. ${p.amount.toStringAsFixed(2)} | '
            'Due ${formatIsoDate(p.dueDate)} | ${p.status(from: now).label}',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.utilities)) {
      final bills = await utilityStorage.loadBills();
      final history = await utilityStorage.loadHistory();
      sectionCounts[PdfReportSection.utilities] = bills.length + history.length;
      addHeading(
        'Utility Bills (${bills.length}) & Payments (${history.length})',
      );
      if (bills.isEmpty && history.isEmpty) {
        addEntry('No utility bills or payment history recorded.');
      } else {
        for (final b in bills) {
          addEntry(
            '${b.title} (${b.type.label}) | Rs. ${b.amount.toStringAsFixed(2)} | ${b.statusLabel(from: now)}',
          );
        }
        for (final h in history) {
          addEntry(
            'Payment: ${h.billTitle} | Rs. ${h.amount.toStringAsFixed(2)} | '
            '${formatIsoDate(h.paidAt)} via ${h.method}${h.reference.isNotEmpty ? ' (${h.reference})' : ''}',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.sharedExpenses)) {
      final expenses = await expenseStorage.loadExpenses();
      sectionCounts[PdfReportSection.sharedExpenses] = expenses.length;
      addHeading('Shared Expenses (${expenses.length})');
      if (expenses.isEmpty) {
        addEntry('No shared expenses recorded.');
      } else {
        for (final e in expenses) {
          addEntry(
            '${e.title} (${e.category.label}) | Rs. ${e.amount.toStringAsFixed(2)} | '
            'Paid by ${e.paidBy} | ${e.settled ? 'Settled' : 'Unsettled'}',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.inspections)) {
      final reports = await inspectionStorage.loadReports();
      sectionCounts[PdfReportSection.inspections] = reports.length;
      addHeading('House Inspections (${reports.length})');
      if (reports.isEmpty) {
        addEntry('No house inspection reports recorded.');
      } else {
        for (final r in reports) {
          addEntry(
            '${r.propertyName} (${r.type.label}) | ${formatIsoDate(r.inspectedAt)} | '
            '${r.items.length} rooms, ${r.damageCount} damages, ${r.photoCount} photos',
          );
          for (final item in r.items) {
            addEntry(
              '  - ${item.room} [${item.severity.label}]: '
              '${item.damageNotes.isNotEmpty ? item.damageNotes : 'No notes'} (${item.photos.length} photos)',
            );
          }
        }
      }
    }

    if (sections.contains(PdfReportSection.repairs)) {
      final repairs = await repairStorage.loadRepairs();
      sectionCounts[PdfReportSection.repairs] = repairs.length;
      addHeading('Repairs & Tasks (${repairs.length})');
      if (repairs.isEmpty) {
        addEntry('No repair tasks recorded.');
      } else {
        for (final rep in repairs) {
          addEntry(
            '${rep.title} (${rep.category.label}) | ${rep.status.label} | '
            'Rs. ${rep.cost.toStringAsFixed(2)}',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.complaints)) {
      final complaints = await complaintStorage.loadComplaints();
      sectionCounts[PdfReportSection.complaints] = complaints.length;
      addHeading('Complaints & Tracking (${complaints.length})');
      if (complaints.isEmpty) {
        addEntry('No complaints submitted.');
      } else {
        for (final c in complaints) {
          addEntry(
            '${c.title} (${c.category.label}, ${c.priority.label}) | ${c.status.label}',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.documents)) {
      final docs = await vaultStorage.loadDocuments();
      sectionCounts[PdfReportSection.documents] = docs.length;
      addHeading('Document Vault (${docs.length})');
      if (docs.isEmpty) {
        addEntry('No vault documents stored.');
      } else {
        for (final d in docs) {
          final exp = d.expiresAt != null
              ? ' | Expires ${formatIsoDate(d.expiresAt!)}'
              : '';
          addEntry(
            '${d.title} (${d.category.singularLabel})$exp',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.budgets)) {
      final budgets = await budgetStorage.loadBudgets();
      sectionCounts[PdfReportSection.budgets] = budgets.length;
      addHeading('Rental Budgets (${budgets.length})');
      if (budgets.isEmpty) {
        addEntry('No rental budgets saved.');
      } else {
        for (final b in budgets) {
          addEntry(
            '${b.name} | Monthly: Rs. ${b.monthlyTotal.toStringAsFixed(0)} | '
            'Annual: Rs. ${b.annualEstimate.toStringAsFixed(0)}',
          );
        }
      }
    }

    if (sections.contains(PdfReportSection.analytics)) {
      final payments = await paymentStorage.loadPayments();
      final utilityBills = await utilityStorage.loadBills();
      final utilityHistory = await utilityStorage.loadHistory();
      final sharedExpenses = await expenseStorage.loadExpenses();
      final repairs = await repairStorage.loadRepairs();
      final analytics = ExpenseAnalyticsReport.buildReport(
        referenceDate: now,
        monthCount: 6,
        payments: payments,
        utilityBills: utilityBills,
        utilityHistory: utilityHistory,
        sharedExpenses: sharedExpenses,
        repairs: repairs,
      );
      sectionCounts[PdfReportSection.analytics] =
          analytics.months.where((m) => m.total > 0).length;
      addHeading('Expense Analytics (Last 6 Months)');
      addEntry(
        'Total Spend: Rs. ${analytics.totalSpend.toStringAsFixed(2)} | '
        'Monthly Avg: Rs. ${analytics.averageMonthlySpend.toStringAsFixed(2)}',
      );
      for (final m in analytics.months) {
        if (m.total > 0) {
          addEntry(
            '${m.shortLabel} ${m.month.year}: Rs. ${m.total.toStringAsFixed(0)} '
            '(Rent ${m.rentTotal.toStringAsFixed(0)}, Utilities ${m.utilitiesTotal.toStringAsFixed(0)}, '
            'Shared ${m.sharedTotal.toStringAsFixed(0)}, Repairs ${m.repairsTotal.toStringAsFixed(0)})',
          );
        }
      }
    }

    final bytes = pdf.buildBytes();
    final stamp =
        '${formatIsoDate(now)}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final fileName = 'rental_report_$stamp.pdf';

    final String savedPath;
    if (fileWriter != null) {
      savedPath = await fileWriter!(fileName, bytes, outputDirectory);
    } else {
      final dir = outputDirectory ?? Directory.systemTemp;
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(bytes, flush: true);
      savedPath = file.path;
    }

    final result = PdfExportResult(
      fileName: fileName,
      savedPath: savedPath,
      bytes: bytes,
      sectionCounts: sectionCounts,
      previewLines: previewLines,
      generatedAt: now,
    );

    final history = await loadHistory();
    final nextHistory = [
      PdfExportHistoryItem(
        id: now.microsecondsSinceEpoch.toString(),
        fileName: fileName,
        filePath: savedPath,
        sizeBytes: bytes.length,
        recordCount: result.totalRecords,
        sections: sections.toList(),
        exportedAt: now,
      ),
      ...history,
    ];
    await saveHistory(nextHistory);

    return result;
  }
}
