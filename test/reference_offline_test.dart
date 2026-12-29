import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_delivery/core/constants/api_endpoints.dart';
import 'package:ydan_biad_delivery/core/constants/app_enums.dart';
import 'package:ydan_biad_delivery/core/errors/exceptions.dart';
import 'package:ydan_biad_delivery/core/network/api_client.dart';
import 'package:ydan_biad_delivery/core/reference/reference_data.dart';
import 'package:ydan_biad_delivery/core/storage/cache_helper.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_remote_data_source.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_task_store.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/repositories/courier_repository_impl.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';

import 'fixtures.dart';

/// Ahmed 2026-12-29: unified reference (GET /api/reference, backend
/// PR #123) cached with version/ETag + label fallback, and offline
/// reads from cache with online-only mutations («غير متصل
/// بالإنترنت»).
Map<String, dynamic> referencePayload({String version = 'v1'}) => {
  'version': version,
  'statuses': {
    'shipment': [
      {
        'code': 'awaiting_pickup',
        'label_ar': 'عند المرسل',
        'label_en': 'With the Sender',
        'color': '#b45309',
        'order': 1,
      },
      {
        'code': 'at_source_branch',
        'label_ar': 'في فرع الإرسال',
        'label_en': 'At the Sending Branch',
        'color': '#c2410c',
        'order': 3,
      },
      {
        'code': 'at_destination_branch',
        'label_ar': 'في فرع التسليم',
        'label_en': 'At the Delivery Branch',
        'color': '#c2410c',
        'order': 5,
      },
      {
        'code': 'cancelled',
        'label_ar': 'ملغاة',
        'label_en': 'Cancelled',
        'color': '#b91c1c',
        'order': 8,
      },
      {
        'code': 'on_hold',
        'label_ar': 'معلقة',
        'label_en': 'On Hold',
        'color': '#b45309',
        'order': 9,
      },
    ],
    'task': [
      {'code': 'scheduled', 'label_ar': 'لم تُنجز', 'label_en': 'Not Done'},
      {
        'code': 'in_progress',
        'label_ar': 'قيد الإنجاز',
        'label_en': 'In Progress',
      },
      {'code': 'completed', 'label_ar': 'منجزة', 'label_en': 'Done'},
      {'code': 'cancelled', 'label_ar': 'ملغاة', 'label_en': 'Cancelled'},
      {'code': 'on_hold', 'label_ar': 'معلقة', 'label_en': 'On Hold'},
    ],
  },
  'jobs': [],
  'permissions': [],
  'company': {'name_ar': 'يد بيد'},
  'terms': {'ar': '', 'en': ''},
  'faq': [],
  'limits': {'password_min': 8},
  'vehicle_types': [],
  'templates': {},
};

class _FakeClient implements ConditionalGetClient {
  _FakeClient({this.online = true});

  bool online;
  String? seenIfNoneMatch;
  String? seenPath;
  int conditionalCalls = 0;

  @override
  Future<ConditionalGetResult> getConditional(
    String path, {
    String? ifNoneMatch,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    conditionalCalls++;
    seenPath = path;
    seenIfNoneMatch = ifNoneMatch;
    if (!online) throw const NoInternetException();
    if (ifNoneMatch == '"ref-all-v1"') {
      return const ConditionalGetResult(statusCode: 304, etag: '"ref-all-v1"');
    }
    return ConditionalGetResult(
      statusCode: 200,
      data: referencePayload(),
      etag: '"ref-all-v1"',
    );
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    if (!online) throw const NoInternetException();
    if (path == ApiEndpoints.courierTasks) {
      return {
        'data': [pickupTaskJson()],
        'counts': {'all': 1, 'pickup': 1, 'delivery': 0},
        'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
      };
    }
    return {'shipment': pickupTaskJson(), 'task_kind': 'pickup'};
  }

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async {
    if (!online) throw const NoInternetException();
    return {'shipment': pickupTaskJson()};
  }

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();
}

Future<CacheHelper> _cache() async {
  SharedPreferences.setMockInitialValues({});
  return CacheHelper(await SharedPreferences.getInstance());
}

void main() {
  setUp(() => ReferenceLabels.current = ReferenceData.fallback);

  test('fallback labels carry the unified terminology', () {
    expect(ReferenceLabels.shipment('at_source_branch'), 'في فرع الإرسال');
    expect(ReferenceLabels.shipment('at_destination_branch'), 'في فرع التسليم');
    expect(ReferenceLabels.taskState(CourierTaskState.notDone), 'لم تُنجز');
    expect(
      ReferenceLabels.taskState(CourierTaskState.inProgress),
      'قيد الإنجاز',
    );
    expect(ReferenceLabels.taskState(CourierTaskState.done), 'منجزة');
    expect(ReferenceLabels.task('cancelled'), 'ملغاة');
    expect(ReferenceLabels.task('on_hold'), 'معلقة');
  });

  test('refresh caches payload + version + ETag, then 304 keeps it', () async {
    final cache = await _cache();
    final client = _FakeClient();
    final store = ReferenceStore(cache, client);

    final first = await store.refresh();
    expect(client.seenPath, ApiEndpoints.reference);
    expect(client.seenIfNoneMatch, isNull);
    expect(first.version, 'v1');
    expect(store.etag, '"ref-all-v1"');
    expect(store.version, 'v1');
    expect(ReferenceLabels.shipment('at_source_branch'), 'في فرع الإرسال');

    // Second refresh sends the cached ETag; 304 keeps the cache.
    final second = await store.refresh();
    expect(client.seenIfNoneMatch, '"ref-all-v1"');
    expect(second.version, 'v1');
    expect(store.etag, '"ref-all-v1"');

    // A fresh store over the same cache loads it offline.
    ReferenceLabels.current = ReferenceData.fallback;
    final reloaded = ReferenceStore(cache, _FakeClient(online: false));
    expect(reloaded.loadCached().version, 'v1');
    final offline = await reloaded.refresh();
    expect(offline.version, 'v1');
    expect(ReferenceLabels.task('scheduled'), 'لم تُنجز');
  });

  test('offline refresh with no cache keeps fallback labels', () async {
    final store = ReferenceStore(await _cache(), _FakeClient(online: false));
    final result = await store.refresh();
    expect(result.version, '');
    expect(ReferenceLabels.shipment('awaiting_pickup'), 'عند المرسل');
  });

  test('offline: cached tasks/details served, mutations refused', () async {
    final cache = await _cache();
    final client = _FakeClient();
    final store = CourierTaskStore(cache);
    final repo = CourierRepositoryImpl(
      CourierRemoteDataSource(client),
      store: store,
    );

    // Online read fills the cache.
    final live = await repo.tasks();
    expect(live.isSuccess, isTrue);
    expect(live.valueOrNull!.fromCache, isFalse);
    expect(live.valueOrNull!.items.single.id, 12525);

    client.online = false;

    final offlinePage = await repo.tasks();
    expect(offlinePage.isSuccess, isTrue);
    expect(offlinePage.valueOrNull!.fromCache, isTrue);
    expect(offlinePage.valueOrNull!.items.single.trackingNumber, 'YB-12525');

    final offlineDetail = await repo.task(12525);
    expect(offlineDetail.isSuccess, isTrue);
    expect(offlineDetail.valueOrNull!.id, 12525);

    // Unknown detail offline: honest refusal, no fabrication.
    final missing = await repo.task(999);
    expect(missing.isSuccess, isFalse);
    expect(missing.failureOrNull!.message, 'غير متصل بالإنترنت');

    // Mutations are online-only.
    for (final mutation in [
      () => repo.holdTask(12525),
      () => repo.resumeTask(12525),
      () => repo.startDelivery(12525),
      () => repo.verifyDelivery(12525, '123456'),
      () => repo.verifyPickup(12525, '123456'),
      () => repo.holdTransferTrip(7),
      () => repo.resumeTransferTrip(7),
    ]) {
      final result = await mutation();
      expect(result.isSuccess, isFalse);
      expect(result.failureOrNull!.message, 'غير متصل بالإنترنت');
    }
  });

  test('offline with empty cache refuses the list honestly', () async {
    final repo = CourierRepositoryImpl(
      CourierRemoteDataSource(_FakeClient(online: false)),
      store: CourierTaskStore(await _cache()),
    );
    final result = await repo.tasks();
    expect(result.isSuccess, isFalse);
    expect(result.failureOrNull!.message, 'غير متصل بالإنترنت');
  });

  test('cached task round-trips through the store for details', () async {
    final store = CourierTaskStore(await _cache());
    await store.cacheTasks([DeliveryTask.fromJson(pickupTaskJson())]);
    expect(store.cachedTasks.single.status, ShipmentStatus.awaitingPickup);
  });
}
