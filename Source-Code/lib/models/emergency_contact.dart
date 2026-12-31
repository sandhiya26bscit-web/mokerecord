import 'dart:convert';

enum ContactRole {
  emergency('Emergency'),
  landlord('Landlord / Owner'),
  maintenance('Maintenance'),
  security('Building Security'),
  neighbor('Neighbor / Roommate'),
  other('Other');

  const ContactRole(this.label);

  final String label;

  static ContactRole fromName(String? value) {
    return ContactRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => ContactRole.other,
    );
  }
}

class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.name,
    this.role = ContactRole.landlord,
    required this.phone,
    this.notes = '',
    this.isPinned = false,
  });

  final String id;
  final String name;
  final ContactRole role;
  final String phone;
  final String notes;
  final bool isPinned;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        phone.toLowerCase().contains(q) ||
        role.label.toLowerCase().contains(q) ||
        notes.toLowerCase().contains(q);
  }

  EmergencyContact copyWith({
    String? id,
    String? name,
    ContactRole? role,
    String? phone,
    String? notes,
    bool? isPinned,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role.name,
        'phone': phone,
        'notes': notes,
        'isPinned': isPinned,
      };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String,
      name: json['name'] as String,
      role: ContactRole.fromName(json['role'] as String?),
      phone: json['phone'] as String,
      notes: (json['notes'] as String?) ?? '',
      isPinned: (json['isPinned'] as bool?) ?? false,
    );
  }

  static String encodeList(List<EmergencyContact> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<EmergencyContact> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EmergencyContact.fromJson)
        .toList();
  }

  static const List<EmergencyContact> quickHelplines = [
    EmergencyContact(
      id: 'helpline_112',
      name: 'National Emergency',
      role: ContactRole.emergency,
      phone: '112',
      notes: 'Police, Fire & Medical emergency dispatch',
      isPinned: true,
    ),
    EmergencyContact(
      id: 'helpline_101',
      name: 'Fire Brigade',
      role: ContactRole.emergency,
      phone: '101',
      notes: 'Fire & gas leak emergency response',
      isPinned: true,
    ),
    EmergencyContact(
      id: 'helpline_108',
      name: 'Ambulance',
      role: ContactRole.emergency,
      phone: '108',
      notes: 'Emergency medical transport',
      isPinned: true,
    ),
    EmergencyContact(
      id: 'helpline_1091',
      name: 'Women Helpline',
      role: ContactRole.emergency,
      phone: '1091',
      notes: '24/7 safety & distress assistance',
      isPinned: true,
    ),
  ];
}

enum SafetyTopic {
  fireAndGas('Fire & Gas'),
  electrical('Electrical'),
  security('Locks & Security'),
  waterAndFlood('Water & Leaks'),
  tenantRights('Tenant Safety');

  const SafetyTopic(this.label);

  final String label;
}

class SafetyGuideline {
  const SafetyGuideline({
    required this.id,
    required this.topic,
    required this.title,
    required this.summary,
    required this.actionTip,
  });

  final String id;
  final SafetyTopic topic;
  final String title;
  final String summary;
  final String actionTip;

  static const List<SafetyGuideline> standardGuidelines = [
    SafetyGuideline(
      id: 'safe_gas_1',
      topic: SafetyTopic.fireAndGas,
      title: 'Check gas regulator & ventilation',
      summary:
          'Inspect LPG hose or piped gas connections for cracks and ensure kitchen vents stay unobstructed.',
      actionTip:
          'If you smell gas: do not flip electrical switches, turn off the regulator valve, open windows, and exit before calling 101.',
    ),
    SafetyGuideline(
      id: 'safe_fire_2',
      topic: SafetyTopic.fireAndGas,
      title: 'Locate fire exits & extinguishers',
      summary:
          'Confirm unobstructed stairwell exits and check the pressure gauge on floor fire extinguishers.',
      actionTip:
          'Keep hallway shoes and flashlights accessible near the main door.',
    ),
    SafetyGuideline(
      id: 'safe_elec_1',
      topic: SafetyTopic.electrical,
      title: 'Label main MCB / breaker panel',
      summary:
          'Know where the main power isolator and RCCB/ELCB trip switch are located before moving in.',
      actionTip:
          'Switch off the main breaker immediately if you notice sparking, burning smell, or water near sockets.',
    ),
    SafetyGuideline(
      id: 'safe_sec_1',
      topic: SafetyTopic.security,
      title: 'Verify locks, peephole & spare keys',
      summary:
          'Test deadbolts, balcony latches, and window grilles; request re-keying if previous tenant keys were not accounted for.',
      actionTip:
          'Share building security and landlord numbers with all roommates on day one.',
    ),
    SafetyGuideline(
      id: 'safe_water_1',
      topic: SafetyTopic.waterAndFlood,
      title: 'Locate main water shutoff valve',
      summary:
          'Identify the bathroom, kitchen, and main supply shutoff valves to stop pipe bursts quickly.',
      actionTip:
          'Photograph active leaks immediately for inspection and repair records.',
    ),
    SafetyGuideline(
      id: 'safe_rights_1',
      topic: SafetyTopic.tenantRights,
      title: 'Keep signed agreement & receipts backed up',
      summary:
          'Store verified lease copies, landlord ID details, and advance payment receipts offline and in the Document Vault.',
      actionTip:
          'Insist on written notice before non-emergency landlord entry.',
    ),
  ];
}
