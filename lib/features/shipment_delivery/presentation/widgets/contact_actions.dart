import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/app_validators.dart';

/// External contact actions for a task's party (sender / recipient).
///
/// All three open the matching external app through url_launcher;
/// when the device cannot open the link, the number/link is copied
/// to the clipboard instead and the courier is told so — nothing
/// fails silently.
final Set<String> _openingLinks = {};

Future<void> _openOrCopy(
  BuildContext context,
  Uri uri,
  String clipboardText,
) async {
  // A rapid double tap must not open the external app twice.
  if (!_openingLinks.add(uri.toString())) return;
  try {
    await _openOrCopyOnce(context, uri, clipboardText);
  } finally {
    _openingLinks.remove(uri.toString());
  }
}

Future<void> _openOrCopyOnce(
  BuildContext context,
  Uri uri,
  String clipboardText,
) async {
  final l10n = context.l10n;
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!context.mounted) return;
  if (opened) return;
  await Clipboard.setData(ClipboardData(text: clipboardText));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.cannotOpenLink)));
}

/// Opens the dialer with the number (the dialer still needs the
/// courier to press call).
Future<void> callPhone(BuildContext context, String phone) async {
  final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  await _openOrCopy(
    context,
    Uri(scheme: 'tel', path: digits),
    phone,
  );
  // When the dialer did not open, _openOrCopy already copied the
  // number and explained why; when it did open there is nothing
  // more to say.
}

/// Opens the WhatsApp chat with the number via its wa.me link.
Future<void> openWhatsApp(BuildContext context, String phone) async {
  final local = AppValidators.normalizeYemeniPhone(phone);
  final international = local == null
      ? phone.replaceAll(RegExp(r'[^0-9]'), '')
      : '967$local';
  await _openOrCopy(
    context,
    Uri.parse('https://wa.me/$international'),
    'https://wa.me/$international',
  );
}

/// Opens the address in Google Maps at the customer's coordinates.
/// Falls back to a text search for the written address when the
/// task carries no coordinates.
Future<void> openOnGoogleMaps(
  BuildContext context, {
  double? latitude,
  double? longitude,
  required String addressQuery,
}) async {
  final query = latitude != null && longitude != null
      ? '$latitude,$longitude'
      : addressQuery;
  final uri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query='
    '${Uri.encodeComponent(query)}',
  );
  await _openOrCopy(context, uri, uri.toString());
}
