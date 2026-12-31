import 'package:shared_preferences/shared_preferences.dart';

import '../models/property_option.dart';

class PropertyComparisonStorage {
  const PropertyComparisonStorage();

  static const storageKey = 'property_comparisons_v1';

  Future<List<PropertyOption>> loadProperties() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return PropertyOption.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveProperties(List<PropertyOption> properties) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      PropertyOption.encodeList(properties),
    );
  }
}
