/// Backend numbers do not always arrive as JSON numbers: decimal
/// columns can ride as strings («2.50»), and a typed/stored value
/// can carry Arabic-Indic digits or a comma decimal separator.
/// Every weight/price/count parse goes through here so a real
/// value is never silently dropped to «لم يوزن بعد» / 0 just
/// because of its shape (weight audit, 2026-12-28).
double? parseBackendDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is! String) return null;
  var text = value.trim();
  if (text.isEmpty) return null;
  // Arabic-Indic (٠-٩) and Extended Arabic-Indic (۰-۹) digits.
  text = text.replaceAllMapped(RegExp(r'[٠-٩۰-۹]'), (m) {
    final code = m.group(0)!.codeUnitAt(0);
    final digit = code >= 0x06F0 ? code - 0x06F0 : code - 0x0660;
    return '$digit';
  });
  // Arabic decimal separator ٫ and thousands separator ٬.
  text = text.replaceAll('٬', '').replaceAll('٫', '.');
  // A comma is a decimal separator («2,5») unless it groups
  // thousands («4,500» / «4,500.25»).
  if (text.contains(',')) {
    final groupsThousands = RegExp(r'^-?\d{1,3}(,\d{3})+(\.\d+)?$');
    text = groupsThousands.hasMatch(text)
        ? text.replaceAll(',', '')
        : text.replaceAll(',', '.');
  }
  // Spaces can group thousands too («4 500»).
  text = text.replaceAll(RegExp(r'\s+'), '');
  return double.tryParse(text);
}

int? parseBackendInt(Object? value) => parseBackendDouble(value)?.round();

/// Weights are stored/displayed at 2 decimals; sums of parcel
/// weights round the same way the backend records them, so
/// 0.1 + 0.2 reads 0.30 kg, never 0.30000000000000004.
double roundWeightKg(double value) => (value * 100).round() / 100;
