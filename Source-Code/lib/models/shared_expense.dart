import 'dart:convert';

enum ExpenseCategory {
  utilities('Utilities'),
  internet('Internet'),
  groceries('Groceries'),
  cleaning('Cleaning'),
  maintenance('Maintenance'),
  other('Other');

  const ExpenseCategory(this.label);

  final String label;

  static ExpenseCategory fromName(String? value) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => ExpenseCategory.utilities,
    );
  }
}

enum SplitMode {
  equal('Equal Split'),
  custom('Custom Shares');

  const SplitMode(this.label);

  final String label;

  static SplitMode fromName(String? value) {
    return SplitMode.values.firstWhere(
      (m) => m.name == value,
      orElse: () => SplitMode.equal,
    );
  }
}

class SettlementTransfer {
  const SettlementTransfer({
    required this.from,
    required this.to,
    required this.amount,
  });

  final String from;
  final String to;
  final double amount;
}

class SharedExpense {
  const SharedExpense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.paidBy,
    required this.participants,
    this.splitMode = SplitMode.equal,
    this.customShares = const {},
    this.settled = false,
    required this.createdAt,
  });

  final String id;
  final String title;
  final ExpenseCategory category;
  final double amount;
  final String paidBy;
  final List<String> participants;
  final SplitMode splitMode;
  final Map<String, double> customShares;
  final bool settled;
  final DateTime createdAt;

  double get perPersonEqualShare =>
      participants.isEmpty ? 0.0 : amount / participants.length;

  Map<String, double> shareBreakdown() {
    if (participants.isEmpty) return const {};
    if (splitMode == SplitMode.equal) {
      final share = amount / participants.length;
      return {for (final person in participants) person: share};
    }
    return {
      for (final person in participants) person: customShares[person] ?? 0.0,
    };
  }

  static Map<String, double> netBalances(List<SharedExpense> expenses) {
    final balances = <String, double>{};
    for (final expense in expenses) {
      if (expense.settled) continue;
      balances[expense.paidBy] =
          (balances[expense.paidBy] ?? 0.0) + expense.amount;
      final shares = expense.shareBreakdown();
      for (final entry in shares.entries) {
        balances[entry.key] = (balances[entry.key] ?? 0.0) - entry.value;
      }
    }
    return balances;
  }

  static List<SettlementTransfer> calculateSettlements(
    List<SharedExpense> expenses,
  ) {
    const epsilon = 0.01;
    final balances = netBalances(expenses);

    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];

    for (final entry in balances.entries) {
      if (entry.value < -epsilon) {
        debtors.add(MapEntry(entry.key, -entry.value));
      } else if (entry.value > epsilon) {
        creditors.add(MapEntry(entry.key, entry.value));
      }
    }

    debtors.sort((a, b) => a.key.compareTo(b.key));
    creditors.sort((a, b) => a.key.compareTo(b.key));

    final transfers = <SettlementTransfer>[];
    var i = 0;
    var j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final transferAmount =
          debtor.value < creditor.value ? debtor.value : creditor.value;

      if (transferAmount >= epsilon) {
        transfers.add(
          SettlementTransfer(
            from: debtor.key,
            to: creditor.key,
            amount: double.parse(transferAmount.toStringAsFixed(2)),
          ),
        );
      }

      final remainingDebt = debtor.value - transferAmount;
      final remainingCredit = creditor.value - transferAmount;

      if (remainingDebt < epsilon) {
        i++;
      } else {
        debtors[i] = MapEntry(debtor.key, remainingDebt);
      }

      if (remainingCredit < epsilon) {
        j++;
      } else {
        creditors[j] = MapEntry(creditor.key, remainingCredit);
      }
    }

    return transfers;
  }

  SharedExpense copyWith({
    String? id,
    String? title,
    ExpenseCategory? category,
    double? amount,
    String? paidBy,
    List<String>? participants,
    SplitMode? splitMode,
    Map<String, double>? customShares,
    bool? settled,
    DateTime? createdAt,
  }) {
    return SharedExpense(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      participants: participants ?? this.participants,
      splitMode: splitMode ?? this.splitMode,
      customShares: customShares ?? this.customShares,
      settled: settled ?? this.settled,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'amount': amount,
        'paidBy': paidBy,
        'participants': participants,
        'splitMode': splitMode.name,
        'customShares': customShares,
        'settled': settled,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SharedExpense.fromJson(Map<String, dynamic> json) {
    final rawParticipants = json['participants'];
    final participants = rawParticipants is List
        ? rawParticipants.whereType<String>().toList()
        : const <String>[];

    final rawShares = json['customShares'];
    final customShares = <String, double>{};
    if (rawShares is Map) {
      for (final entry in rawShares.entries) {
        final key = entry.key;
        final val = entry.value;
        if (key is String && val is num) {
          customShares[key] = val.toDouble();
        }
      }
    }

    return SharedExpense(
      id: json['id'] as String,
      title: json['title'] as String,
      category: ExpenseCategory.fromName(json['category'] as String?),
      amount: (json['amount'] as num).toDouble(),
      paidBy: json['paidBy'] as String,
      participants: participants,
      splitMode: SplitMode.fromName(json['splitMode'] as String?),
      customShares: customShares,
      settled: (json['settled'] as bool?) ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  static String encodeList(List<SharedExpense> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<SharedExpense> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(SharedExpense.fromJson)
        .toList();
  }
}
