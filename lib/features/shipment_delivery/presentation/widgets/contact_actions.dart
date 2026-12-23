import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/phone_normalizer.dart';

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

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Opens the dialer with the number (the dialer still needs the
/// courier to press call). A missing number says so plainly
/// ([missingMessage] names the party, e.g. the sender); an
/// invalid one is named invalid — never a silent empty dialer.
Future<void> callPhone(
  BuildContext context,
  String phone, {
  String? missingMessage,
}) async {
  final uri = dialerUri(phone);
  if (uri == null) {
    _showMessage(
      context,
      phone.trim().isEmpty
          ? (missingMessage ?? context.l10n.phoneNotAvailable)
          : context.l10n.phoneNumberInvalid,
    );
    return;
  }
  await _openOrCopy(context, uri, phone);
  // When the dialer did not open, _openOrCopy already copied the
  // number and explained why; when it did open there is nothing
  // more to say.
}

/// Opens the WhatsApp chat with the number: the WhatsApp app's
/// own deep link first (the conversation opens inside WhatsApp),
/// then the https://wa.me link as fallback, then copying the
/// wa.me link with a plain explanation. A missing number says
/// so plainly ([missingMessage] names the party, e.g. the
/// sender) and an invalid one is named invalid — the courier
/// is never sent to a generic wa.me page or the wrong chat.
Future<void> openWhatsApp(
  BuildContext context,
  String phone, {
  String? missingMessage,
}) async {
  final appUri = whatsAppAppUri(phone);
  final webUri = whatsAppWebUri(phone);
  if (appUri == null || webUri == null) {
    _showMessage(
      context,
      phone.trim().isEmpty
          ? (missingMessage ?? context.l10n.phoneNotAvailable)
          : context.l10n.phoneNumberInvalid,
    );
    return;
  }
  // A rapid double tap must not open WhatsApp twice.
  if (!_openingLinks.add(webUri.toString())) return;
  try {
    for (final uri in [appUri, webUri]) {
      var opened = false;
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        opened = false;
      }
      if (!context.mounted) return;
      if (opened) return;
    }
    await Clipboard.setData(ClipboardData(text: webUri.toString()));
    if (!context.mounted) return;
    _showMessage(context, context.l10n.cannotOpenLink);
  } finally {
    _openingLinks.remove(webUri.toString());
  }
}

/// The ordered deep links that open the customer's location,
/// pinned at the real coordinates: `geo:` with coordinates AND a
/// label first (the `q=lat,lng(label)` form is what makes Google
/// Maps drop the pin on the customer instead of opening on the
/// courier's own position), then the Google Maps web search and
/// directions URLs with the same coordinates, then a text search
/// for the written address when the task carries no usable
/// coordinates. Empty when there is neither point nor address.
List<Uri> googleMapsCandidates({
  double? latitude,
  double? longitude,
  required String addressQuery,
  String? label,
}) {
  final hasPoint =
      latitude != null &&
      longitude != null &&
      latitude != 0 &&
      longitude != 0 &&
      latitude.abs() <= 90 &&
      longitude.abs() <= 180;
  final address = addressQuery.trim();
  final pinLabel = (label?.trim().isNotEmpty ?? false)
      ? label!.trim()
      : (address.isNotEmpty ? address : 'موقع العميل');
  return [
    if (hasPoint) ...[
      Uri.parse(
        'geo:$latitude,$longitude'
        '?q=$latitude,$longitude(${Uri.encodeComponent(pinLabel)})',
      ),
      Uri.parse(
        'https://www.google.com/maps/search/?api=1'
        '&query=${Uri.encodeComponent('$latitude,$longitude')}',
      ),
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1'
        '&destination=${Uri.encodeComponent('$latitude,$longitude')}',
      ),
    ],
    if (address.isNotEmpty)
      Uri.parse(
        'https://www.google.com/maps/search/?api=1'
        '&query=${Uri.encodeComponent(address)}',
      ),
  ];
}

/// Opens the customer's location in Google Maps (or the device's
/// maps app) pinned at the real coordinates, trying
/// [googleMapsCandidates] in order and finally copying the best
/// link with a plain explanation — the courier is never left on
/// an empty map.
Future<void> openOnGoogleMaps(
  BuildContext context, {
  double? latitude,
  double? longitude,
  required String addressQuery,
  String? label,
}) async {
  final candidates = googleMapsCandidates(
    latitude: latitude,
    longitude: longitude,
    addressQuery: addressQuery,
    label: label,
  );

  if (candidates.isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'لا يوجد موقع محدد لهذا العميل بعد — اعتمد على العنوان '
            'المكتوب أو اتصل بالعميل',
          ),
        ),
      );
    return;
  }

  for (final uri in candidates) {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!context.mounted) return;
    if (opened) return;
  }

  // Nothing opened: copy the best link and say so plainly.
  await Clipboard.setData(ClipboardData(text: candidates.last.toString()));
  if (!context.mounted) return;
  final l10n = context.l10n;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.cannotOpenLink)));
}
