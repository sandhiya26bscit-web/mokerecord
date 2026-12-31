import 'package:shared_preferences/shared_preferences.dart';

import '../models/emergency_contact.dart';

class EmergencySafetyStorage {
  const EmergencySafetyStorage();

  static const contactsStorageKey = 'emergency_contacts_v1';
  static const checkedTipsStorageKey = 'rental_safety_checked_v1';

  Future<List<EmergencyContact>> loadContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(contactsStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return EmergencyContact.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveContacts(List<EmergencyContact> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      contactsStorageKey,
      EmergencyContact.encodeList(contacts),
    );
  }

  Future<Set<String>> loadCheckedTipIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(checkedTipsStorageKey);
    return list != null ? list.toSet() : <String>{};
  }

  Future<void> saveCheckedTipIds(Set<String> tipIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(checkedTipsStorageKey, tipIds.toList());
  }
}
