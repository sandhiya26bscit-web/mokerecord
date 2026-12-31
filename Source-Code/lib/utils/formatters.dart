String formatCurrency(
  double amount, {
  bool mask = false,
  int decimals = 2,
}) {
  if (mask) return '₹••••';
  return '₹${amount.toStringAsFixed(decimals)}';
}

String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String formatDateTimeShort(DateTime date) {
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  return '${formatIsoDate(date)} $hh:$mm';
}
