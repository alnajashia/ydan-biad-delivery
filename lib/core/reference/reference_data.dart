import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../constants/api_endpoints.dart';
import '../constants/app_enums.dart';
import '../constants/storage_keys.dart';
import '../errors/error_messages.dart';
import '../network/api_client.dart';
import '../storage/cache_helper.dart';

/// One status row of `GET /api/reference`
/// (`statuses.shipment[]` / `statuses.task[]`): the backend is the
/// single source for the label words and colour of every status.
class ReferenceStatusLabel {
  const ReferenceStatusLabel({
    required this.code,
    required this.labelAr,
    required this.labelEn,
    this.color,
    this.order = 0,
  });

  final String code;
  final String labelAr;
  final String labelEn;
  final String? color;
  final int order;

  String label({required bool english}) =>
      english && labelEn.trim().isNotEmpty ? labelEn : labelAr;

  static ReferenceStatusLabel? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final code = raw['code']?.toString() ?? '';
    if (code.isEmpty) return null;
    return ReferenceStatusLabel(
      code: code,
      labelAr: raw['label_ar']?.toString() ?? '',
      labelEn: raw['label_en']?.toString() ?? '',
      color: raw['color']?.toString(),
      order: raw['order'] is num ? (raw['order'] as num).toInt() : 0,
    );
  }
}

/// The parsed `GET /api/reference` payload (backend PR #123):
/// `version` plus the status label lists this app renders. The
/// whole payload is cached verbatim on-device, so labels keep
/// working offline and before login.
class ReferenceData {
  const ReferenceData({
    required this.version,
    required this.shipmentStatuses,
    required this.taskStatuses,
    required this.raw,
  });

  final String version;
  final List<ReferenceStatusLabel> shipmentStatuses;
  final List<ReferenceStatusLabel> taskStatuses;

  /// The payload exactly as served (jobs, permissions, company,
  /// terms, FAQ, limits, vehicle types, templates ride along).
  final Map<String, dynamic> raw;

  static ReferenceData? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final statuses = map['statuses'];
    List<ReferenceStatusLabel> list(String key) {
      if (statuses is! Map) return const [];
      final rows = statuses[key];
      if (rows is! List) return const [];
      return rows
          .map(ReferenceStatusLabel.fromJson)
          .whereType<ReferenceStatusLabel>()
          .toList();
    }

    final shipment = list('shipment');
    final task = list('task');
    if (shipment.isEmpty && task.isEmpty) return null;
    return ReferenceData(
      version: map['version']?.toString() ?? '',
      shipmentStatuses: shipment,
      taskStatuses: task,
      raw: map,
    );
  }

  String? shipmentLabel(String code, {required bool english}) {
    for (final row in shipmentStatuses) {
      if (row.code == code && row.labelAr.trim().isNotEmpty) {
        return row.label(english: english);
      }
    }
    return null;
  }

  String? taskLabel(String code, {required bool english}) {
    for (final row in taskStatuses) {
      if (row.code == code && row.labelAr.trim().isNotEmpty) {
        return row.label(english: english);
      }
    }
    return null;
  }

  /// Built-in labels (Ahmed, 2026-12-29) used until the first
  /// successful fetch and whenever the cache is empty: فرع الإرسال /
  /// فرع التسليم, and لم تُنجز / قيد الإنجاز / منجزة / ملغاة / معلقة.
  /// The server payload replaces them as soon as it lands.
  static const ReferenceData fallback = ReferenceData(
    version: '',
    raw: {},
    shipmentStatuses: [
      ReferenceStatusLabel(
        code: 'awaiting_pickup',
        labelAr: 'عند المرسل',
        labelEn: 'With the Sender',
      ),
      ReferenceStatusLabel(
        code: 'to_source_branch',
        labelAr: 'في طريقها إلى فرع الإرسال',
        labelEn: 'On Its Way to the Sending Branch',
      ),
      ReferenceStatusLabel(
        code: 'at_source_branch',
        labelAr: 'في فرع الإرسال',
        labelEn: 'At the Sending Branch',
      ),
      ReferenceStatusLabel(
        code: 'in_transit',
        labelAr: 'في طريقها إلى فرع التسليم',
        labelEn: 'On Its Way to the Delivery Branch',
      ),
      ReferenceStatusLabel(
        code: 'at_destination_branch',
        labelAr: 'في فرع التسليم',
        labelEn: 'At the Delivery Branch',
      ),
      ReferenceStatusLabel(
        code: 'out_for_delivery',
        labelAr: 'في طريقها إلى المستلم',
        labelEn: 'On Its Way to the Recipient',
      ),
      ReferenceStatusLabel(
        code: 'delivered',
        labelAr: 'تم التسليم',
        labelEn: 'Delivered',
      ),
      ReferenceStatusLabel(
        code: 'cancelled',
        labelAr: 'ملغاة',
        labelEn: 'Cancelled',
      ),
      ReferenceStatusLabel(
        code: 'on_hold',
        labelAr: 'معلقة',
        labelEn: 'On Hold',
      ),
    ],
    taskStatuses: [
      ReferenceStatusLabel(
        code: 'scheduled',
        labelAr: 'لم تُنجز',
        labelEn: 'Not Done',
      ),
      ReferenceStatusLabel(
        code: 'in_progress',
        labelAr: 'قيد الإنجاز',
        labelEn: 'In Progress',
      ),
      ReferenceStatusLabel(
        code: 'completed',
        labelAr: 'منجزة',
        labelEn: 'Done',
      ),
      ReferenceStatusLabel(
        code: 'cancelled',
        labelAr: 'ملغاة',
        labelEn: 'Cancelled',
      ),
      ReferenceStatusLabel(
        code: 'on_hold',
        labelAr: 'معلقة',
        labelEn: 'On Hold',
      ),
    ],
  );
}

/// The labels the UI renders right now: the cached server payload
/// when one exists, else [ReferenceData.fallback]. Updated by
/// [ReferenceStore] at startup and on every successful refresh.
abstract final class ReferenceLabels {
  static ReferenceData current = ReferenceData.fallback;

  /// Bumped whenever a fetched/cached payload replaces the
  /// labels, so the root widget rebuilds and a backend-renamed
  /// status label shows without restarting the app.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  static void replaced(ReferenceData data) {
    current = data;
    revision.value++;
  }

  static bool get _english => ErrorMessageLocale.isEnglish;

  /// Shipment status label from the reference payload, or null
  /// when the payload carries no such code (caller falls back to
  /// its localized string).
  static String? shipment(String code, {bool? english}) =>
      current.shipmentLabel(code, english: english ?? _english);

  /// Task/trip status label (`scheduled`, `in_progress`,
  /// `completed`, `cancelled`, `on_hold`) from the payload.
  static String? task(String code, {bool? english}) =>
      current.taskLabel(code, english: english ?? _english);

  /// The courier's own task-state label, mapped onto the backend
  /// task codes (لم تُنجز = scheduled, منجزة = completed).
  static String taskState(CourierTaskState state) {
    final code = switch (state) {
      CourierTaskState.notDone => 'scheduled',
      CourierTaskState.inProgress => 'in_progress',
      CourierTaskState.onHold => 'on_hold',
      CourierTaskState.done => 'completed',
    };
    return task(code) ?? state.label;
  }
}

/// Fetches and caches `GET /api/reference` with its version/ETag:
/// the cached ETag rides as `If-None-Match`, an unchanged payload
/// answers a bodyless 304 and the cache stays; a changed payload
/// replaces payload + ETag + version together. Any failure
/// (offline included) keeps the cached copy — or the built-in
/// fallback labels when nothing was ever fetched.
class ReferenceStore {
  ReferenceStore(this._cache, this._client);

  final CacheHelper _cache;
  final ApiClient _client;

  ReferenceData get current => ReferenceLabels.current;
  String? get etag => _cache.getString(StorageKeys.referenceEtag);
  String? get version => _cache.getString(StorageKeys.referenceVersion);

  /// Loads the cached payload into [ReferenceLabels] (startup,
  /// before any network call). Returns what is in effect.
  ReferenceData loadCached() {
    final raw = _cache.getString(StorageKeys.referencePayload);
    if (raw != null) {
      try {
        final parsed = ReferenceData.fromJson(jsonDecode(raw));
        if (parsed != null) ReferenceLabels.replaced(parsed);
      } catch (_) {
        // A corrupt cache never blocks startup: fallback labels.
      }
    }
    return ReferenceLabels.current;
  }

  /// One conditional refresh. Never throws: offline keeps the
  /// cached/fallback labels exactly as they are.
  Future<ReferenceData> refresh() async {
    try {
      final client = _client;
      if (client is ConditionalGetClient) {
        final result = await client.getConditional(
          ApiEndpoints.reference,
          ifNoneMatch: etag,
          public: true,
        );
        if (result.notModified) return loadCached();
        await _save(result.data, result.etag);
      } else {
        final data = await _client.get(ApiEndpoints.reference, public: true);
        await _save(data, null);
      }
    } catch (_) {
      // Offline / server error: cached labels stay in effect.
    }
    return ReferenceLabels.current;
  }

  Future<void> _save(Object? data, String? etag) async {
    final parsed = ReferenceData.fromJson(data);
    if (parsed == null) return;
    ReferenceLabels.replaced(parsed);
    await _cache.setString(
      StorageKeys.referencePayload,
      jsonEncode(parsed.raw),
    );
    if (parsed.version.isNotEmpty) {
      await _cache.setString(StorageKeys.referenceVersion, parsed.version);
    }
    if (etag != null && etag.isNotEmpty) {
      await _cache.setString(StorageKeys.referenceEtag, etag);
    }
  }
}
