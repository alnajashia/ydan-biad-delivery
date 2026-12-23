/// Pure phone normalization for external contact actions
/// (WhatsApp / dialer). Kept free of Flutter so every case is
/// unit-testable.
///
/// Returns the full international number as digits only
/// (country code + subscriber number, no `+`), or null when the
/// input cannot be a real mobile number — callers must then tell
/// the courier plainly instead of opening a broken link.
String? normalizeInternationalPhone(String? raw) {
  if (raw == null) return null;
  var digits = _toAsciiDigits(raw).replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;

  // International call prefix: 00967… → 967…
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.isEmpty) return null;

  // Yemeni number already carrying the country code:
  // 967 + 9 digits starting with 7 (an optional trunk 0 after
  // the country code is dropped). A 967 number that is not a
  // 9-digit mobile starting with 7 cannot have WhatsApp.
  if (digits.startsWith('967')) {
    var local = digits.substring(3);
    if (local.startsWith('0')) local = local.substring(1);
    if (local.length == 9 && local.startsWith('7')) return '967$local';
    return null;
  }

  // Yemeni local forms: 7xxxxxxxx or 07xxxxxxxx.
  if (digits.length == 9 && digits.startsWith('7')) return '967$digits';
  if (digits.length == 10 && digits.startsWith('07')) {
    return '967${digits.substring(1)}';
  }

  // Any other full international number (country code included,
  // 10–15 digits, never a trunk 0) is kept exactly as dialed —
  // a non-Yemeni recipient must not be mangled into a Yemeni one.
  if (digits.length >= 10 && digits.length <= 15 && !digits.startsWith('0')) {
    return digits;
  }

  // Empty, too short, a bare local number that is not a Yemeni
  // mobile, or an over-long string: not a usable number.
  return null;
}

/// The `https://wa.me/<digits>` link for [raw], or null when the
/// number is missing/invalid.
Uri? whatsAppWebUri(String? raw) {
  final digits = normalizeInternationalPhone(raw);
  if (digits == null) return null;
  return Uri.parse('https://wa.me/$digits');
}

/// The WhatsApp app's own deep link for [raw]
/// (`whatsapp://send?phone=<digits>`), or null when the number
/// is missing/invalid. Tried before the wa.me link so the chat
/// opens inside WhatsApp itself instead of a browser page.
Uri? whatsAppAppUri(String? raw) {
  final digits = normalizeInternationalPhone(raw);
  if (digits == null) return null;
  return Uri.parse('whatsapp://send?phone=$digits');
}

/// The dialer URI for [raw] (`tel:+<digits>`), or null when the
/// number is missing/invalid.
Uri? dialerUri(String? raw) {
  final digits = normalizeInternationalPhone(raw);
  if (digits == null) return null;
  return Uri(scheme: 'tel', path: '+$digits');
}

/// Arabic-Indic (٠١٢٣٤٥٦٧٨٩) and Eastern Arabic (۰۱۲۳۴۵۶۷۸۹)
/// digits become ASCII, so a number typed/stored with them is
/// not silently stripped to nothing.
String _toAsciiDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + rune - 0x0660);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + rune - 0x06F0);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
