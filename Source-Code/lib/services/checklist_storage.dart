import 'package:shared_preferences/shared_preferences.dart';

import '../models/agreement_checklist.dart';

class ChecklistStorage {
  const ChecklistStorage();

  static const storageKey = 'agreement_checklists_v1';

  Future<List<AgreementChecklist>> loadChecklists() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return AgreementChecklist.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveChecklists(List<AgreementChecklist> checklists) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      AgreementChecklist.encodeList(checklists),
    );
  }
}
