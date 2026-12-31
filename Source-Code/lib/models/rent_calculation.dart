class RentCalculation {
  const RentCalculation({
    required this.monthlyRent,
    required this.months,
    required this.advance,
    required this.fees,
  });

  final double monthlyRent;
  final int months;
  final double advance;
  final double fees;

  double get rentSubtotal => monthlyRent * months;

  double get total => rentSubtotal + advance + fees;

  static RentCalculation? tryParse({
    required String monthlyRentText,
    required String monthsText,
    required String advanceText,
    required String feesText,
  }) {
    final monthlyRent = double.tryParse(monthlyRentText.trim());
    final months = int.tryParse(monthsText.trim());
    final advance =
        advanceText.trim().isEmpty ? 0.0 : double.tryParse(advanceText.trim());
    final fees =
        feesText.trim().isEmpty ? 0.0 : double.tryParse(feesText.trim());

    if (monthlyRent == null || monthlyRent < 0) return null;
    if (months == null || months < 1) return null;
    if (advance == null || advance < 0) return null;
    if (fees == null || fees < 0) return null;

    return RentCalculation(
      monthlyRent: monthlyRent,
      months: months,
      advance: advance,
      fees: fees,
    );
  }
}
