import 'package:shared_preferences/shared_preferences.dart';

import '../models/timeline_event.dart';
import 'agreement_storage.dart';
import 'checklist_storage.dart';
import 'complaint_storage.dart';
import 'expense_storage.dart';
import 'inspection_storage.dart';
import 'payment_storage.dart';
import 'repair_storage.dart';
import 'utility_storage.dart';
import 'vault_storage.dart';

class TimelineStorage {
  const TimelineStorage({
    this.paymentStorage = const PaymentStorage(),
    this.utilityStorage = const UtilityStorage(),
    this.expenseStorage = const ExpenseStorage(),
    this.agreementStorage = const AgreementStorage(),
    this.checklistStorage = const ChecklistStorage(),
    this.inspectionStorage = const InspectionStorage(),
    this.complaintStorage = const ComplaintStorage(),
    this.repairStorage = const RepairStorage(),
    this.vaultStorage = const VaultStorage(),
  });

  static const customStorageKey = 'rental_timeline_custom_v1';

  final PaymentStorage paymentStorage;
  final UtilityStorage utilityStorage;
  final ExpenseStorage expenseStorage;
  final AgreementStorage agreementStorage;
  final ChecklistStorage checklistStorage;
  final InspectionStorage inspectionStorage;
  final ComplaintStorage complaintStorage;
  final RepairStorage repairStorage;
  final VaultStorage vaultStorage;

  Future<List<TimelineEvent>> loadCustomEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(customStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return TimelineEvent.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveCustomEvents(List<TimelineEvent> events) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      customStorageKey,
      TimelineEvent.encodeList(events),
    );
  }

  Future<List<TimelineEvent>> loadAllEvents({DateTime? clock}) async {
    final now = clock ?? DateTime.now();
    final events = <TimelineEvent>[];

    events.addAll(await loadCustomEvents());

    for (final p in await paymentStorage.loadPayments()) {
      events.add(
        TimelineEvent(
          id: 'pay_${p.id}',
          title: p.title,
          subtitle: '${p.category.label} · ${p.reminderLabel(from: now)}',
          category: TimelineCategory.payment,
          occurredAt: p.paidAt ?? p.dueDate,
          amount: p.amount,
          statusLabel: p.status(from: now).label,
          isPayment: true,
        ),
      );
    }

    for (final h in await utilityStorage.loadHistory()) {
      events.add(
        TimelineEvent(
          id: 'util_hist_${h.id}',
          title: '${h.billTitle} Paid',
          subtitle: '${h.type.label} · ${h.method}${h.reference.isNotEmpty ? ' (${h.reference})' : ''}',
          category: TimelineCategory.payment,
          occurredAt: h.paidAt,
          amount: h.amount,
          statusLabel: 'Paid',
          isPayment: true,
        ),
      );
    }

    for (final b in await utilityStorage.loadBills()) {
      if (!b.isPaid) {
        events.add(
          TimelineEvent(
            id: 'util_bill_${b.id}',
            title: '${b.title} Due',
            subtitle: '${b.type.label}${b.provider.isNotEmpty ? ' · ${b.provider}' : ''}',
            category: TimelineCategory.payment,
            occurredAt: b.dueDate,
            amount: b.amount,
            statusLabel: b.isOverdue(from: now) ? 'Overdue' : 'Unpaid',
            isPayment: true,
          ),
        );
      }
    }

    for (final e in await expenseStorage.loadExpenses()) {
      events.add(
        TimelineEvent(
          id: 'exp_${e.id}',
          title: e.title,
          subtitle: '${e.category.label} · Paid by ${e.paidBy} (${e.participants.length} split)',
          category: TimelineCategory.payment,
          occurredAt: e.createdAt,
          amount: e.amount,
          statusLabel: e.settled ? 'Settled' : 'Unsettled',
          isPayment: true,
        ),
      );
    }

    for (final a in await agreementStorage.loadAgreements()) {
      events.add(
        TimelineEvent(
          id: 'agr_${a.id}',
          title: '${a.propertyName} Agreement',
          subtitle: a.alertLabel(from: now),
          category: TimelineCategory.agreement,
          occurredAt: a.expiryDate,
          amount: a.monthlyRent,
          statusLabel: a.needsRenewalAlert(from: now) ? 'Renewal Alert' : 'Active',
        ),
      );
    }

    for (final c in await checklistStorage.loadChecklists()) {
      events.add(
        TimelineEvent(
          id: 'chk_${c.id}',
          title: '${c.agreementName} Checklist',
          subtitle: '${c.verifiedCount}/${c.totalCount} clauses verified',
          category: TimelineCategory.agreement,
          occurredAt: c.signedAt ?? c.updatedAt,
          statusLabel: c.isVerifiedAndSigned ? 'Signed' : 'In Progress',
        ),
      );
    }

    for (final r in await inspectionStorage.loadReports()) {
      events.add(
        TimelineEvent(
          id: 'ins_${r.id}',
          title: '${r.propertyName} (${r.type.label})',
          subtitle: '${r.damageCount} damage notes · ${r.photoCount} photos',
          category: TimelineCategory.inspection,
          occurredAt: r.inspectedAt,
          statusLabel: r.highestSeverity.label,
        ),
      );
    }

    for (final t in await complaintStorage.loadComplaints()) {
      events.add(
        TimelineEvent(
          id: 'cmp_${t.id}',
          title: t.title,
          subtitle: '${t.category.label} · ${t.priority.label} priority',
          category: TimelineCategory.maintenance,
          occurredAt: t.updatedAt,
          statusLabel: t.status.label,
        ),
      );
    }

    for (final rep in await repairStorage.loadRepairs()) {
      events.add(
        TimelineEvent(
          id: 'rep_${rep.id}',
          title: rep.title,
          subtitle: rep.category.label,
          category: TimelineCategory.maintenance,
          occurredAt: rep.completedAt ?? rep.recordedAt,
          amount: rep.cost > 0 ? rep.cost : null,
          statusLabel: rep.status.label,
          isPayment: !rep.isPending && rep.cost > 0,
        ),
      );
    }

    for (final doc in await vaultStorage.loadDocuments()) {
      final expiryLabel = doc.expiryLabel(from: now);
      final needsRenewal = doc.needsRenewalNotification(from: now);
      events.add(
        TimelineEvent(
          id: 'doc_${doc.id}',
          title: doc.title,
          subtitle: [
            doc.category.singularLabel,
            if (doc.fileName.isNotEmpty) doc.fileName,
            if (expiryLabel.isNotEmpty) expiryLabel,
          ].join(' · '),
          category: TimelineCategory.document,
          occurredAt: doc.addedAt,
          statusLabel: needsRenewal
              ? doc.expiryStatus(from: now).label
              : 'Archived',
        ),
      );
      if (doc.expiresAt != null && needsRenewal) {
        events.add(
          TimelineEvent(
            id: 'doc_exp_${doc.id}',
            title: '${doc.title} Renewal Due',
            subtitle: '${doc.category.singularLabel} · $expiryLabel',
            category: TimelineCategory.document,
            occurredAt: doc.expiresAt!,
            statusLabel: doc.expiryStatus(from: now).label,
          ),
        );
      }
    }

    events.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return events;
  }
}
