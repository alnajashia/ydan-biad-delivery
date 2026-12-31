/// One notification row from GET /notifications (the shared
/// notifications resource used by every staff role).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    this.shipmentId,
    this.createdAt,
  });

  final int id;
  final int? shipmentId;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;

  /// Every labelled code in the body, in order, de-duplicated
  /// (customer app, Ahmed 2026-12-30): anchored to a «رمز …:»
  /// label so phone numbers are never mistaken for a code; the
  /// list shows only a copy icon beside each code.
  List<String> get codes {
    final pattern = RegExp(
      r'رمز[^:：\n]{0,40}[:：]\s*([A-Za-z0-9][A-Za-z0-9-]{3,})',
    );
    final seen = <String>{};
    return [
      for (final match in pattern.allMatches(body))
        if (seen.add(match.group(1)!)) match.group(1)!,
    ];
  }

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    isRead: isRead ?? this.isRead,
    shipmentId: shipmentId,
    createdAt: createdAt,
  );

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      shipmentId: (json['shipment_id'] as num?)?.toInt(),
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      isRead: json['is_read'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

/// One page of notifications plus the unread counter.
class NotificationPage {
  const NotificationPage({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;
}
