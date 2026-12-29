import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/constants/api_endpoints.dart';
import 'package:ydan_biad_delivery/core/constants/app_enums.dart';
import 'package:ydan_biad_delivery/core/network/api_client.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_remote_data_source.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/assigned_tasks_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/transfer_trip_details_screen.dart';

import 'fixtures.dart';

/// Ahmed 2026-12-29: «معلقة» (on_hold) for the courier — «تعليق»
/// from «لم تُنجز» / «قيد الإنجاز» with an optional reason,
/// «استئناف» back to `previous_status`, chip + filter «معلقة»,
/// for shipment tasks and transfer trips alike.
Map<String, dynamic> heldPickupJson() => {
  ...pickupTaskJson(),
  'status': 'on_hold',
  'previous_status': 'awaiting_pickup',
  'held_at': '2026-12-29T10:30:00.000000Z',
  'hold_reason': 'المرسل غير موجود',
  'updated_at': '2026-12-29T10:30:00.000000Z',
};

Map<String, dynamic> transferTripJson({String status = 'in_progress'}) => {
  'id': 7,
  'trip_number': 'TRF-000007',
  'kind': 'branch_transfer_trip',
  'status': status,
  'source_branch': {'name': 'فرع السبعين'},
  'destination_branch': {'name': 'فرع التحرير'},
  'shipments_count': 1,
  'shipments': [
    {'tracking_number': 'YD-100', 'total_weight': 2.5, 'parcels_count': 1},
  ],
  if (status == 'in_progress') 'transfer_code': '482913',
  if (status == 'on_hold') ...{
    'previous_status': 'in_progress',
    'held_at': '2026-12-29T10:30:00.000000Z',
    'hold_reason': 'ازدحام',
    'transfer_code': '482913',
  },
};

class _RecordingClient implements ApiClient {
  final List<(String, Object?)> posts = [];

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
    posts.add((path, data));
    final held = path.endsWith('/hold');
    if (path.contains('transfer-trips')) {
      return {
        'transfer_trip': transferTripJson(
          status: held ? 'on_hold' : 'in_progress',
        ),
      };
    }
    return {'shipment': held ? heldPickupJson() : pickupTaskJson()};
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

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

void main() {
  test('on_hold task state, fields and round-trip', () {
    final task = DeliveryTask.fromJson(heldPickupJson());
    expect(task.isOnHold, isTrue);
    expect(task.canResume, isTrue);
    expect(task.canHold, isFalse);
    expect(task.previousStatus, ShipmentStatus.awaitingPickup);
    expect(task.heldAt, isNotNull);
    expect(task.holdReason, 'المرسل غير موجود');
    expect(
      courierTaskStateFor(task.status, inProgress: true),
      CourierTaskState.onHold,
    );
    expect(CourierTaskState.onHold.label, 'معلقة');
    expect(isCurrentTaskStatus(task.status), isTrue);

    final cached = DeliveryTask.fromJson(task.toJson());
    expect(cached.isOnHold, isTrue);
    expect(cached.holdReason, 'المرسل غير موجود');
    expect(cached.previousStatus, ShipmentStatus.awaitingPickup);

    // «تعليق» only from current (لم تُنجز / قيد الإنجاز) statuses.
    expect(pickupTask().canHold, isTrue);
    expect(deliveryTask().canHold, isTrue);
    expect(deliveryTask(status: 'out_for_delivery').canHold, isTrue);
    expect(deliveryTask(status: 'delivered').canHold, isFalse);
    expect(deliveryTask(status: 'delivered').canResume, isFalse);
  });

  test('resumed copy never resurrects the old hold reason', () {
    final held = DeliveryTask.fromJson(heldPickupJson());
    final resumed = DeliveryTask.fromJson({
      ...pickupTaskJson(),
      'updated_at': '2026-12-29T11:00:00.000000Z',
    }).withFallbackFrom(held);
    expect(resumed.isOnHold, isFalse);
    expect(resumed.holdReason, isNull);
    expect(resumed.previousStatus, isNull);
    expect(resumed.isNewerThan(held), isTrue);
    expect(held.isNewerThan(resumed), isFalse);
  });

  test('transfer trip on_hold parses and stays held in the store', () async {
    final trip = BranchTransferTripTask.fromJson(
      transferTripJson(status: 'on_hold'),
    );
    expect(trip.isOnHold, isTrue);
    expect(trip.statusLabel, 'معلقة');
    expect(trip.canResume, isTrue);
    expect(trip.canHold, isFalse);
    expect(trip.previousStatus, 'in_progress');
    expect(trip.holdReason, 'ازدحام');
    expect(BranchTransferTripTask.fromJson(transferTripJson()).canHold, isTrue);

    final store = await testTaskStore();
    await store.cacheTransferTrips([trip]);
    // Absent from a complete live list: still «معلقة», never
    // «منجزة» by absence and never dropped.
    await store.cacheTransferTrips(const []);
    expect(store.cachedTransferTrips.single.isOnHold, isTrue);
    expect(store.cachedTransferTrips.single.holdReason, 'ازدحام');
  });

  test('hold/resume hit the contracted paths with hold_reason', () async {
    expect(ApiEndpoints.courierHold(5), '/courier/tasks/5/hold');
    expect(ApiEndpoints.courierResume(5), '/courier/tasks/5/resume');
    expect(
      ApiEndpoints.courierTransferTripHold(7),
      '/courier/transfer-trips/7/hold',
    );
    expect(
      ApiEndpoints.courierTransferTripResume(7),
      '/courier/transfer-trips/7/resume',
    );

    final client = _RecordingClient();
    final remote = CourierRemoteDataSource(client);
    final held = await remote.holdTask(12525, reason: ' المرسل غير موجود ');
    expect(held.isOnHold, isTrue);
    expect(client.posts.last.$1, '/courier/tasks/12525/hold');
    expect(client.posts.last.$2, {'hold_reason': 'المرسل غير موجود'});

    final resumed = await remote.resumeTask(12525);
    expect(resumed.status, ShipmentStatus.awaitingPickup);
    expect(client.posts.last.$1, '/courier/tasks/12525/resume');

    final heldTrip = await remote.holdTransferTrip(7);
    expect(heldTrip.isOnHold, isTrue);
    expect(client.posts.last.$1, '/courier/transfer-trips/7/hold');
    expect(client.posts.last.$2, <String, dynamic>{});

    final resumedTrip = await remote.resumeTransferTrip(7);
    expect(resumedTrip.isInProgress, isTrue);
    expect(client.posts.last.$1, '/courier/transfer-trips/7/resume');
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrapScreen(home));
    await tester.pumpAndSettle();
  }

  testWidgets('task details: تعليق with reason, then استئناف', (tester) async {
    final repository = FakeCourierRepository(tasks: [pickupTask()]);
    final store = await testTaskStore();
    await pump(
      tester,
      DeliveryTaskDetailsScreen(
        task: pickupTask(),
        repository: repository,
        store: store,
      ),
    );
    expect(find.text('تعليق'), findsOneWidget);
    expect(find.text('استئناف'), findsNothing);

    await tester.ensureVisible(find.text('تعليق'));
    await tester.tap(find.text('تعليق'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'المرسل غير موجود');
    await tester.tap(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.text('تعليق'),
          )
          .last,
    );
    await tester.pumpAndSettle();

    expect(repository.heldTaskIds, [12525]);
    expect(repository.heldTaskReasons, ['المرسل غير موجود']);
    expect(find.text('معلقة'), findsWidgets);
    expect(find.text('المرسل غير موجود'), findsOneWidget);
    expect(find.text('استئناف'), findsOneWidget);
    expect(find.text('بدء مهمة الاستلام'), findsNothing);

    await tester.ensureVisible(find.text('استئناف'));
    await tester.tap(find.text('استئناف'));
    await tester.pumpAndSettle();
    expect(repository.resumedTaskIds, [12525]);
    expect(find.text('تعليق'), findsOneWidget);
    expect(find.text('استئناف'), findsNothing);
  });

  testWidgets('transfer details: تعليق, then استئناف', (tester) async {
    final trip = BranchTransferTripTask.fromJson(transferTripJson());
    final repository = FakeCourierRepository(
      tasks: const [],
      transferTrips: [trip],
    );
    final store = await testTaskStore();
    await pump(
      tester,
      TransferTripDetailsScreen(
        trip: trip,
        repository: repository,
        store: store,
      ),
    );
    expect(find.text('تعليق'), findsOneWidget);
    await tester.ensureVisible(find.text('تعليق'));
    await tester.tap(find.text('تعليق'));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.text('تعليق'),
          )
          .last,
    );
    await tester.pumpAndSettle();
    expect(repository.heldTripIds, [7]);
    expect(find.text('معلقة'), findsWidgets);
    expect(find.text('استئناف'), findsOneWidget);

    await tester.ensureVisible(find.text('استئناف'));
    await tester.tap(find.text('استئناف'));
    await tester.pumpAndSettle();
    expect(repository.resumedTripIds, [7]);
    expect(find.textContaining('قيد الإنجاز'), findsWidgets);
    expect(find.text('تعليق'), findsOneWidget);
  });

  testWidgets('assigned tasks: معلقة filter with count', (tester) async {
    final held = DeliveryTask.fromJson(heldPickupJson());
    final repository = FakeCourierRepository(tasks: [held, deliveryTask()]);
    final store = await testTaskStore();
    await pump(
      tester,
      AssignedTasksScreen(repository: repository, store: store),
    );
    expect(find.text('معلقة (1)'), findsOneWidget);
    await tester.ensureVisible(find.text('معلقة (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معلقة (1)'));
    await tester.pumpAndSettle();
    expect(find.text('YB-12525'), findsOneWidget);
    expect(find.text('معلقة'), findsWidgets);
    expect(find.text('YB-12526'), findsNothing);
  });
}
