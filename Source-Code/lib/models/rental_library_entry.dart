import 'dart:convert';

enum LibraryEntryKind {
  faq('FAQ'),
  guide('Guide');

  const LibraryEntryKind(this.label);

  final String label;

  static LibraryEntryKind fromName(String? value) {
    return LibraryEntryKind.values.firstWhere(
      (k) => k.name == value,
      orElse: () => LibraryEntryKind.faq,
    );
  }
}

enum LibraryTopic {
  agreements('Agreements'),
  depositsAndRent('Deposits & Rent'),
  inspections('Inspections'),
  maintenance('Maintenance'),
  tenantRights('Tenant Rights'),
  moveInOut('Move-In & Move-Out');

  const LibraryTopic(this.label);

  final String label;

  static LibraryTopic fromName(String? value) {
    return LibraryTopic.values.firstWhere(
      (t) => t.name == value,
      orElse: () => LibraryTopic.agreements,
    );
  }
}

class RentalLibraryEntry {
  const RentalLibraryEntry({
    required this.id,
    required this.title,
    required this.kind,
    required this.topic,
    required this.summary,
    required this.content,
    this.tags = const [],
    this.isCustom = false,
  });

  final String id;
  final String title;
  final LibraryEntryKind kind;
  final LibraryTopic topic;
  final String summary;
  final String content;
  final List<String> tags;
  final bool isCustom;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        summary.toLowerCase().contains(q) ||
        content.toLowerCase().contains(q) ||
        topic.label.toLowerCase().contains(q) ||
        kind.label.toLowerCase().contains(q) ||
        tags.any((tag) => tag.toLowerCase().contains(q));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'kind': kind.name,
        'topic': topic.name,
        'summary': summary,
        'content': content,
        'tags': tags,
        'isCustom': isCustom,
      };

  factory RentalLibraryEntry.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final tags = rawTags is List
        ? rawTags.whereType<String>().toList()
        : const <String>[];
    return RentalLibraryEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      kind: LibraryEntryKind.fromName(json['kind'] as String?),
      topic: LibraryTopic.fromName(json['topic'] as String?),
      summary: (json['summary'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
      tags: tags,
      isCustom: (json['isCustom'] as bool?) ?? true,
    );
  }

  static String encodeList(List<RentalLibraryEntry> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<RentalLibraryEntry> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(RentalLibraryEntry.fromJson)
        .toList();
  }

  static const List<RentalLibraryEntry> builtInEntries = [
    RentalLibraryEntry(
      id: 'faq_deposit_refund',
      title: 'When must a security deposit be refunded?',
      kind: LibraryEntryKind.faq,
      topic: LibraryTopic.depositsAndRent,
      summary:
          'Understand normal wear-and-tear vs. deductible damage before handover.',
      content:
          'Security deposits are typically refunded at handover or within the period stated in your rental agreement after deducting unpaid rent, utility arrears, or damage beyond normal wear and tear. Request an itemized list for any deduction and compare against your move-in inspection photos.',
      tags: ['deposit', 'refund', 'advance', 'deduction'],
    ),
    RentalLibraryEntry(
      id: 'faq_lock_in',
      title: 'What is a lock-in period vs. notice period?',
      kind: LibraryEntryKind.faq,
      topic: LibraryTopic.agreements,
      summary:
          'Clarifies early exit penalties and standard 1-to-2 month notice rules.',
      content:
          'A lock-in period is the minimum duration neither party can terminate without penalty. A notice period is the advance written notice required before vacating after lock-in ends. Always confirm both clauses in writing before signing.',
      tags: ['notice', 'lock-in', 'lease', 'termination'],
    ),
    RentalLibraryEntry(
      id: 'faq_repairs_responsibility',
      title: 'Who pays for plumbing and electrical repairs?',
      kind: LibraryEntryKind.faq,
      topic: LibraryTopic.maintenance,
      summary:
          'Distinguishes minor day-to-day upkeep from structural or major appliance fixes.',
      content:
          'Minor consumables (bulbs, tap washers) are usually handled by tenants, while structural issues, concealed pipe leaks, wiring faults, and major landlord-provided appliance failures are typically the landlord’s responsibility unless caused by misuse.',
      tags: ['repairs', 'plumbing', 'electrical', 'maintenance'],
    ),
    RentalLibraryEntry(
      id: 'faq_landlord_entry',
      title: 'Can a landlord enter the rented home unannounced?',
      kind: LibraryEntryKind.faq,
      topic: LibraryTopic.tenantRights,
      summary:
          'Covers prior notice expectations and emergency entry exceptions.',
      content:
          'Tenants have a right to quiet enjoyment of the premises. Except in genuine emergencies (fire, burst pipe, gas leak), inspections or repair visits should be scheduled with reasonable advance notice (commonly 24 hours) at an agreed time.',
      tags: ['privacy', 'rights', 'entry', 'notice'],
    ),
    RentalLibraryEntry(
      id: 'guide_move_in',
      title: 'Move-In Inspection & Photo Documentation Guide',
      kind: LibraryEntryKind.guide,
      topic: LibraryTopic.inspections,
      summary:
          'Step-by-step walkthrough to protect your deposit on day one.',
      content:
          '1. Photograph every room, wall, ceiling, floor, and balcony in daylight.\n'
          '2. Test all taps, flush valves, switches, fans, AC, and geyser.\n'
          '3. Record opening electricity, water, and gas meter readings.\n'
          '4. Log existing scratches or cracks in House Inspections and share a dated summary with your landlord.',
      tags: ['move-in', 'photos', 'inspection', 'meters'],
    ),
    RentalLibraryEntry(
      id: 'guide_agreement_checklist',
      title: 'Pre-Signing Rental Agreement Verification Guide',
      kind: LibraryEntryKind.guide,
      topic: LibraryTopic.agreements,
      summary:
          'Key clauses to verify before paying advance rent or signing.',
      content:
          '1. Verify monthly rent, maintenance charges, escalation percentage, and deposit amount.\n'
          '2. Confirm landlord ownership or authorized power of attorney.\n'
          '3. Check painting, deep-cleaning, and notice-period terms.\n'
          '4. Store the signed agreement and advance receipt in the Document Vault.',
      tags: ['agreement', 'checklist', 'signing', 'verification'],
    ),
    RentalLibraryEntry(
      id: 'guide_rent_receipts',
      title: 'Rent Receipts & Payment Tracking Guide',
      kind: LibraryEntryKind.guide,
      topic: LibraryTopic.depositsAndRent,
      summary:
          'Best practices for digital payments, receipts, and HRA documentation.',
      content:
          '1. Pay rent via traceable bank transfer or UPI rather than cash whenever possible.\n'
          '2. Save monthly receipts showing tenant name, landlord name, property address, month, and amount.\n'
          '3. Keep landlord PAN details if annual rent exceeds tax exemption thresholds.\n'
          '4. Archive every receipt in the Document Vault.',
      tags: ['receipts', 'tax', 'hra', 'upi', 'payments'],
    ),
    RentalLibraryEntry(
      id: 'guide_move_out',
      title: 'Smooth Move-Out & Handover Checklist',
      kind: LibraryEntryKind.guide,
      topic: LibraryTopic.moveInOut,
      summary:
          'How to settle final utility bills, keys, and deposit return cleanly.',
      content:
          '1. Serve written vacate notice within the contractual window.\n'
          '2. Settle final electricity, water, internet, and shared roommate bills.\n'
          '3. Conduct a joint move-out inspection and photograph clean rooms and final meter readings.\n'
          '4. Obtain written confirmation of key handover and deposit refund timeline.',
      tags: ['move-out', 'handover', 'keys', 'bills'],
    ),
  ];
}
