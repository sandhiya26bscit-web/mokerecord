import 'package:shared_preferences/shared_preferences.dart';

import '../models/vault_document.dart';

class VaultStorage {
  const VaultStorage();

  static const storageKey = 'document_vault_v1';

  Future<List<VaultDocument>> loadDocuments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return VaultDocument.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveDocuments(List<VaultDocument> documents) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      VaultDocument.encodeList(documents),
    );
  }
}
