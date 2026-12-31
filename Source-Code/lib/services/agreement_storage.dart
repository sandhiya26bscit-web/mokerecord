import 'package:shared_preferences/shared_preferences.dart';

import '../models/rental_agreement.dart';

class AgreementStorage {
  const AgreementStorage();

  static const storageKey = 'rental_agreements_v1';

  Future<List<RentalAgreement>> loadAgreements() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return RentalAgreement.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveAgreements(List<RentalAgreement> agreements) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      RentalAgreement.encodeList(agreements),
    );
  }
}
