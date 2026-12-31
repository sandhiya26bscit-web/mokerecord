import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../services/agreement_storage.dart';
import '../services/privacy_security_service.dart';
import '../utils/formatters.dart' show formatCurrency;
import 'agreement_checklist_screen.dart';
import 'document_vault_screen.dart';
import 'payment_calendar_screen.dart';

enum _AgreementFilter { all, alerts, active }

class AgreementsScreen extends StatefulWidget {
  const AgreementsScreen({
    super.key,
    this.storage = const AgreementStorage(),
    this.clock,
  });

  final AgreementStorage storage;
  final DateTime Function()? clock;

  @override
  State<AgreementsScreen> createState() => _AgreementsScreenState();
}

class _AgreementsScreenState extends State<AgreementsScreen> {
  List<RentalAgreement> _agreements = [];
  bool _loading = true;
  _AgreementFilter _filter = _AgreementFilter.all;

  DateTime get _today => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadAgreements();
    if (!mounted) return;
    setState(() {
      _agreements = _sorted(loaded);
      _loading = false;
    });
  }

  List<RentalAgreement> _sorted(List<RentalAgreement> items) {
    final copy = List<RentalAgreement>.from(items);
    copy.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return copy;
  }

  Future<void> _persist(List<RentalAgreement> next) async {
    final sorted = _sorted(next);
    setState(() => _agreements = sorted);
    await widget.storage.saveAgreements(sorted);
  }

  Future<void> _addAgreement() async {
    final created = await showDialog<RentalAgreement>(
      context: context,
      builder: (_) => _AgreementFormDialog(today: _today),
    );
    if (created == null) return;
    await _persist([..._agreements, created]);
  }

  Future<void> _renewAgreement(RentalAgreement agreement) async {
    final renewed = await showDialog<RentalAgreement>(
      context: context,
      builder: (_) => _RenewAgreementDialog(
        agreement: agreement,
        today: _today,
      ),
    );
    if (renewed == null) return;
    final updated = _agreements
        .map((item) => item.id == agreement.id ? renewed : item)
        .toList();
    await _persist(updated);
  }

  Future<void> _deleteAgreement(RentalAgreement agreement) async {
    final updated =
        _agreements.where((item) => item.id != agreement.id).toList();
    await _persist(updated);
  }

  List<RentalAgreement> _visibleAgreements() {
    final now = _today;
    switch (_filter) {
      case _AgreementFilter.all:
        return _agreements;
      case _AgreementFilter.alerts:
        return _agreements
            .where((a) => a.needsRenewalAlert(from: now))
            .toList();
      case _AgreementFilter.active:
        return _agreements
            .where((a) => !a.needsRenewalAlert(from: now))
            .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = _today;

    final expiredCount = _agreements
        .where((a) => a.status(from: now) == AgreementStatus.expired)
        .length;
    final expiringSoonCount = _agreements
        .where((a) => a.status(from: now) == AgreementStatus.expiringSoon)
        .length;
    final alertCount = expiredCount + expiringSoonCount;
    final visible = _visibleAgreements();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agreements & Alerts'),
        actions: [
          IconButton(
            key: const Key('agreements_open_payments_button'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PaymentCalendarScreen(),
              ),
            ),
            tooltip: 'Payment Calendar',
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          IconButton(
            key: const Key('agreements_open_checklist_button'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AgreementChecklistScreen(),
              ),
            ),
            tooltip: 'Agreement Checklists',
            icon: const Icon(Icons.checklist_rtl_outlined),
          ),
          IconButton(
            key: const Key('agreements_open_vault_button'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const DocumentVaultScreen(),
              ),
            ),
            tooltip: 'Document Vault',
            icon: const Icon(Icons.folder_copy_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_agreement_fab'),
        onPressed: _addAgreement,
        icon: const Icon(Icons.add),
        label: const Text('Add Agreement'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  if (alertCount > 0) ...[
                    _RenewalAlertsBanner(
                      expiredCount: expiredCount,
                      expiringSoonCount: expiringSoonCount,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_agreements.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          key: const Key('filter_all_chip'),
                          label: Text('All (${_agreements.length})'),
                          selected: _filter == _AgreementFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _AgreementFilter.all),
                        ),
                        FilterChip(
                          key: const Key('filter_alerts_chip'),
                          label: Text('Alerts ($alertCount)'),
                          selected: _filter == _AgreementFilter.alerts,
                          onSelected: (_) =>
                              setState(() => _filter = _AgreementFilter.alerts),
                        ),
                        FilterChip(
                          key: const Key('filter_active_chip'),
                          label: Text(
                            'Active (${_agreements.length - alertCount})',
                          ),
                          selected: _filter == _AgreementFilter.active,
                          onSelected: (_) =>
                              setState(() => _filter = _AgreementFilter.active),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (visible.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              _agreements.isEmpty
                                  ? Icons.description_outlined
                                  : Icons.check_circle_outline,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _agreements.isEmpty
                                  ? 'No agreements tracked yet'
                                  : 'No agreements match this filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _agreements.isEmpty
                                  ? 'Add a rental agreement to track expiry dates and get renewal alerts.'
                                  : 'Try switching filters to view other agreements.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (final agreement in visible) ...[
                      _AgreementCard(
                        agreement: agreement,
                        today: now,
                        onRenew: () => _renewAgreement(agreement),
                        onDelete: () => _deleteAgreement(agreement),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _RenewalAlertsBanner extends StatelessWidget {
  const _RenewalAlertsBanner({
    required this.expiredCount,
    required this.expiringSoonCount,
  });

  final int expiredCount;
  final int expiringSoonCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasExpired = expiredCount > 0;
    final bgColor =
        hasExpired ? colors.errorContainer : colors.tertiaryContainer;
    final fgColor =
        hasExpired ? colors.onErrorContainer : colors.onTertiaryContainer;

    final parts = <String>[
      if (expiredCount > 0) '$expiredCount expired',
      if (expiringSoonCount > 0) '$expiringSoonCount expiring soon',
    ];
    final totalAlerts = expiredCount + expiringSoonCount;

    return Card(
      key: const Key('renewal_alerts_banner'),
      color: bgColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              hasExpired
                  ? Icons.warning_amber_rounded
                  : Icons.notifications_active_outlined,
              color: fgColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    totalAlerts == 1
                        ? '1 renewal alert'
                        : '$totalAlerts renewal alerts',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    parts.join(' · '),
                    style: textTheme.bodyMedium?.copyWith(color: fgColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgreementCard extends StatelessWidget {
  const _AgreementCard({
    required this.agreement,
    required this.today,
    required this.onRenew,
    required this.onDelete,
  });

  final RentalAgreement agreement;
  final DateTime today;
  final VoidCallback onRenew;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = agreement.status(from: today);

    final (badgeText, badgeBg, badgeFg) = switch (status) {
      AgreementStatus.expired => (
          'Expired',
          colors.errorContainer,
          colors.onErrorContainer,
        ),
      AgreementStatus.expiringSoon => (
          'Renew soon',
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      AgreementStatus.active => (
          'Active',
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
    };

    return Card(
      key: Key('agreement_card_${agreement.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agreement.propertyName,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (agreement.contactName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          agreement.contactName,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeText,
                    style: textTheme.labelSmall?.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Rent: ${formatCurrency(agreement.monthlyRent, mask: PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false)} / month',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Term: ${formatIsoDate(agreement.startDate)} → ${formatIsoDate(agreement.expiryDate)}',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              agreement.alertLabel(from: today),
              style: textTheme.bodySmall?.copyWith(
                color: status == AgreementStatus.active
                    ? colors.primary
                    : badgeFg,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_agreement_${agreement.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('renew_agreement_${agreement.id}'),
                  onPressed: onRenew,
                  icon: const Icon(Icons.autorenew, size: 18),
                  label: const Text('Renew'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AgreementFormDialog extends StatefulWidget {
  const _AgreementFormDialog({required this.today});

  final DateTime today;

  @override
  State<_AgreementFormDialog> createState() => _AgreementFormDialogState();
}

class _AgreementFormDialogState extends State<_AgreementFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _propertyController = TextEditingController();
  final _contactController = TextEditingController();
  final _rentController = TextEditingController();
  final _alertDaysController = TextEditingController(text: '30');

  late DateTime _startDate;
  late DateTime _expiryDate;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    _startDate = RentalAgreement.dateOnly(widget.today);
    _expiryDate = DateTime(_startDate.year + 1, _startDate.month, _startDate.day);
  }

  @override
  void dispose() {
    _propertyController.dispose();
    _contactController.dispose();
    _rentController.dispose();
    _alertDaysController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _expiryDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = RentalAgreement.dateOnly(picked);
      } else {
        _expiryDate = RentalAgreement.dateOnly(picked);
      }
      _dateError = null;
    });
  }

  void _save() {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!_expiryDate.isAfter(_startDate)) {
      setState(() => _dateError = 'Expiry date must be after start date');
      return;
    }
    if (!formValid) return;

    final agreement = RentalAgreement(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      propertyName: _propertyController.text.trim(),
      contactName: _contactController.text.trim(),
      monthlyRent: double.parse(_rentController.text.trim()),
      startDate: _startDate,
      expiryDate: _expiryDate,
      alertDaysBefore: int.parse(_alertDaysController.text.trim()),
    );
    Navigator.of(context).pop(agreement);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Add Agreement'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('agreement_property_field'),
                controller: _propertyController,
                decoration: const InputDecoration(
                  labelText: 'Property name',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter property name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('agreement_contact_field'),
                controller: _contactController,
                decoration: const InputDecoration(
                  labelText: 'Landlord / tenant (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('agreement_rent_field'),
                controller: _rentController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly rent',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = double.tryParse((v ?? '').trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('agreement_start_date_button'),
                onPressed: () => _pickDate(isStart: true),
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text('Start: ${formatIsoDate(_startDate)}'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('agreement_expiry_date_button'),
                onPressed: () => _pickDate(isStart: false),
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text('Expiry: ${formatIsoDate(_expiryDate)}'),
              ),
              if (_dateError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _dateError!,
                  style: TextStyle(color: colors.error, fontSize: 12),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('agreement_alert_days_field'),
                controller: _alertDaysController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Alert days before expiry',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = int.tryParse((v ?? '').trim());
                  if (parsed == null || parsed < 1) {
                    return 'Enter at least 1 day';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save_agreement_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _RenewAgreementDialog extends StatefulWidget {
  const _RenewAgreementDialog({
    required this.agreement,
    required this.today,
  });

  final RentalAgreement agreement;
  final DateTime today;

  @override
  State<_RenewAgreementDialog> createState() => _RenewAgreementDialogState();
}

class _RenewAgreementDialogState extends State<_RenewAgreementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _rentController;
  late DateTime _newExpiryDate;

  @override
  void initState() {
    super.initState();
    _rentController = TextEditingController(
      text: widget.agreement.monthlyRent.toStringAsFixed(0),
    );
    final base = widget.agreement.expiryDate.isAfter(widget.today)
        ? RentalAgreement.dateOnly(widget.agreement.expiryDate)
        : RentalAgreement.dateOnly(widget.today);
    _newExpiryDate = DateTime(base.year + 1, base.month, base.day);
  }

  @override
  void dispose() {
    _rentController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _newExpiryDate,
      firstDate: RentalAgreement.dateOnly(widget.today),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _newExpiryDate = RentalAgreement.dateOnly(picked));
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final updated = widget.agreement.copyWith(
      monthlyRent: double.parse(_rentController.text.trim()),
      expiryDate: _newExpiryDate,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Renew ${widget.agreement.propertyName}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const Key('renew_expiry_date_button'),
              onPressed: _pickExpiry,
              icon: const Icon(Icons.event_available, size: 18),
              label: Text('New expiry: ${formatIsoDate(_newExpiryDate)}'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('renew_rent_field'),
              controller: _rentController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Monthly rent',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final parsed = double.tryParse((v ?? '').trim());
                if (parsed == null || parsed < 0) {
                  return 'Enter a valid non-negative amount';
                }
                return null;
              },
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
          key: const Key('confirm_renew_button'),
          onPressed: _confirm,
          child: const Text('Renew'),
        ),
      ],
    );
  }
}
