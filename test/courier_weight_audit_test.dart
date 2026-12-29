import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/errors/failure.dart';
import 'package:ydan_biad_delivery/core/network/api_client.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_remote_data_source.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/shipment_price_breakdown.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/assigned_tasks_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/parcel_verification_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/parcel_weights_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/system_price_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/transfer_trip_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/widgets/transfer_trip_card.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations_ar.dart';

import 'branch_transfer_trip_test.dart' show tripJson;
import 'fixtures.dart';

class _RecordingApiClient implements ApiClient {
  Object? lastData;
  Map<String, dynamic> response = {
    'shipment': weighedPickupTaskJson(totalWeight: 6.8),
    'branch_confirmation_code': '1234',
    'price': {'shipment_price': '3800.00', 'delivery_fee': '0'},
  };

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
    lastData = data;
    return response;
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
  group('weight parsing (decimal strings, multi-key, parcel sums)', () {
    test('decimal-string total and parcel weights parse', () {
      final json = pickupTaskJson();
      json['total_weight'] = '6.80';
      (json['parcels'] as List)[0]['weight'] = '2.50';
      (json['parcels'] as List)[1]['weight_kg'] = '١٫٨٠';
      (json['parcels'] as List)[2]['actual_weight'] = '2,5';
      final task = DeliveryTask.fromJson(json);
      expect(task.totalWeightKg, 6.8);
      expect(task.parcels.map((p) => p.weightKg), [2.5, 1.8, 2.5]);
    });

    test('total falls back to the parcel sum only when all weighed', () {
      final json = pickupTaskJson();
      final parcels = json['parcels'] as List;
      parcels[0]['weight'] = 0.1;
      parcels[1]['weight'] = 0.2;
      // Third parcel unweighed: no partial total dressed as real.
      expect(DeliveryTask.fromJson(json).totalWeightKg, isNull);
      parcels[2]['weight'] = '1.00';
      expect(DeliveryTask.fromJson(json).totalWeightKg, 1.3);
    });

    test('actual_weight key and string parcel count parse', () {
      final json = pickupTaskJson()
        ..remove('total_weight')
        ..['actual_weight'] = '3.25'
        ..['parcels_count'] = '3';
      final task = DeliveryTask.fromJson(json);
      expect(task.totalWeightKg, 3.25);
      expect(task.parcelCount, 3);
    });
  });

  group('price truth', () {
    test('a real price shows even when this copy has no weight', () {
      final json = pickupTaskJson();
      json['total_price'] = 700;
      final task = DeliveryTask.fromJson(json);
      expect(task.totalWeightKg, isNull);
      expect(task.totalPriceLabelFor(AppLocalizationsAr()), '700 ريال');
      expect(task.totalFeeRial, 700);
      final breakdown = calculatePriceBreakdown(task, 2.5);
      expect(breakdown.shipmentPriceRial, 700);
      expect(breakdown.totalRial, 700);
    });

    test('entered weight never changes the backend-calculated total', () {
      final task = weighedPickupTask(totalWeight: 6.8);
      expect(calculatePriceBreakdown(task, 2.5).shipmentPriceRial, 4500);
    });

    testWidgets('price screen does not present a price calculated for '
        'another weight as the entered weight price', (tester) async {
      final repo = FakeCourierRepository()
        ..pricePreviewFailure = const ServerFailure('تعذر الحساب');
      await tester.pumpWidget(
        wrapScreen(
          SystemPriceScreen(
            task: weighedPickupTask(totalWeight: 6.8),
            totalWeightKg: 2.5,
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('4,500 ريال'), findsNothing);
      expect(find.text('لم يحسب بعد'), findsWidgets);
    });

    test('preview: delivery_fee alias, string amounts, zero rows absent, '
        'flat hides per-kg', () {
      final breakdown = priceBreakdownFromPreview(pickupTask(), 2.5, {
        'shipment_price': '700.00',
        'delivery_fee': '300',
        'price_per_kg': 500,
        'weight_charge': 700,
        'pickup_fee': 0,
        'pricing_mode': 'flat_intra_city',
        'flat_charge': '700',
      })!;
      expect(breakdown.deliveryPriceRial, 300);
      expect(breakdown.totalRial, 1000);
      expect(breakdown.pricePerKgRial, isNull);
      expect(breakdown.pickupFeeRial, isNull);
    });

    testWidgets('price card shows no 0 ريال rows', (tester) async {
      final breakdown = priceBreakdownFromPreview(pickupTask(), 2.5, {
        'shipment_price': 700,
        'delivery_price': 0,
        'price_per_kg': 0,
        'weight_charge': 0,
        'pickup_fee': 0,
        'pricing_mode': 'flat_intra_city',
        'flat_charge': 700,
      })!;
      await tester.pumpWidget(
        wrapScreen(Scaffold(body: PriceBreakdownCard(breakdown: breakdown))),
      );
      expect(find.text('0 ريال'), findsNothing);
      expect(find.text('أجرة النقل داخل المدينة'), findsOneWidget);
      expect(find.text('سعر الكيلو'), findsNothing);
      expect(find.text('لم يُطلب توصيل للمنزل بعد'), findsOneWidget);
    });
  });

  group('transfer trip weight/parcels', () {
    test('string totals parse; sums derive from shipments', () {
      final json = tripJson();
      json['total_weight'] = '3.50';
      final trip = BranchTransferTripTask.fromJson(json);
      expect(trip.totalWeightKg, 3.5);
      expect(trip.totalWeightLabel, '3.50 كجم');
      expect(trip.totalParcelsCount, 3);
      expect(trip.totalParcelsLabel, '3 طرود');
    });

    test('unweighed shipment: partial labelled, never a fake total', () {
      final json = tripJson();
      json['shipments'] = [
        {
          'tracking_number': 'YD-100',
          'recipient_name': 'سالم',
          'total_weight': 2.5,
          'parcels_count': 1,
        },
        {
          'tracking_number': 'YD-101',
          'recipient_name': 'عمر',
          'total_weight': null,
          'parcels_count': 2,
        },
      ];
      final trip = BranchTransferTripTask.fromJson(json);
      expect(trip.totalWeightKg, isNull);
      expect(trip.totalWeightLabel, contains('لم يوزن بعد'));
      expect(trip.totalWeightLabel, contains('2.50 كجم'));
      expect(trip.shipments[1].weightLabel, 'لم يوزن بعد');
      expect(trip.shipments[0].weightLabel, '2.50 كجم');
    });

    testWidgets('card and details show total weight + parcel sum, '
        'shipment rows 2dp / لم يوزن بعد', (tester) async {
      final json = tripJson();
      json['shipments'] = [
        {
          'tracking_number': 'YD-100',
          'recipient_name': 'سالم',
          'total_weight': 2.5,
          'parcels_count': 1,
        },
        {
          'tracking_number': 'YD-101',
          'recipient_name': 'عمر',
          'total_weight': null,
          'parcels_count': 2,
        },
      ];
      final trip = BranchTransferTripTask.fromJson(json);
      await tester.pumpWidget(
        wrapScreen(
          Scaffold(
            body: TransferTripCard(trip: trip, onTap: () {}),
          ),
        ),
      );
      expect(find.textContaining('لم يوزن بعد'), findsOneWidget);
      expect(find.textContaining('إجمالي الطرود: 3 طرود'), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(TransferTripDetailsScreen(trip: trip)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('إجمالي الطرود والوزن'), findsOneWidget);
      expect(find.textContaining('طرد واحد · 2.50 كجم'), findsOneWidget);
      expect(find.textContaining('طردان · لم يوزن بعد'), findsOneWidget);
    });

    test('trip history: in-progress leaving a complete list becomes '
        'done; scheduled is dropped; incomplete proves nothing', () async {
      final store = await testTaskStore();
      final inProgress = BranchTransferTripTask.fromJson(tripJson());
      await store.cacheTransferTrips([inProgress]);
      await store.cacheTransferTrips(const []);
      expect(store.cachedTransferTrips.single.isDone, isTrue);
      expect(store.cachedTransferTrips.single.transferCode, isNull);

      final store2 = await testTaskStore();
      final scheduled = BranchTransferTripTask.fromJson(
        tripJson(status: 'scheduled'),
      );
      await store2.cacheTransferTrips([scheduled]);
      await store2.cacheTransferTrips(const [], liveIsComplete: false);
      expect(store2.cachedTransferTrips, hasLength(1));
      await store2.cacheTransferTrips(const []);
      expect(store2.cachedTransferTrips, isEmpty);
    });

    testWidgets('assigned done filter lists the finished trip', (tester) async {
      final store = await testTaskStore();
      await store.cacheTransferTrips([
        BranchTransferTripTask.fromJson(tripJson()),
      ]);
      final repo = FakeCourierRepository(tasks: const []);
      await tester.pumpWidget(
        wrapScreen(AssignedTasksScreen(repository: repo, store: store)),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.ensureVisible(find.text('منجزة (1)'));
      await tester.pump();
      await tester.tap(find.text('منجزة (1)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('رحلة نقل بين فرعين'), findsOneWidget);
      expect(find.text('منجزة'), findsWidgets);
    });
  });

  group('parcel weights flow', () {
    test(
      'remote sends parcel_weights with preview and verify-pickup',
      () async {
        final client = _RecordingApiClient();
        final remote = CourierRemoteDataSource(client);
        const entries = [
          ParcelWeightEntry(parcelId: 1, weightKg: 2.5),
          ParcelWeightEntry(parcelId: 2, weightKg: 1.8),
          ParcelWeightEntry(parcelId: 3, weightKg: 2.5),
        ];
        await remote.pricePreview(pickupTask(), 6.8, parcelWeights: entries);
        expect(client.lastData, {
          'actual_weight': 6.8,
          'parcel_weights': [
            {'parcel_id': 1, 'weight': 2.5},
            {'parcel_id': 2, 'weight': 1.8},
            {'parcel_id': 3, 'weight': 2.5},
          ],
        });
        await remote.verifyPickup(
          12525,
          '1234',
          actualWeightKg: 6.8,
          parcelWeights: entries,
        );
        expect((client.lastData as Map)['parcel_weights'], hasLength(3));
      },
    );

    testWidgets('weights screen summary shows each parcel and returns '
        'per-parcel entries', (tester) async {
      ParcelWeightsResult? result;
      await tester.pumpWidget(
        wrapScreen(
          Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context)
                      .push<ParcelWeightsResult>(
                        MaterialPageRoute(
                          builder: (_) =>
                              ParcelWeightsScreen(task: pickupTask()),
                        ),
                      );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '2.5');
      await tester.enterText(fields.at(1), '1.8');
      await tester.enterText(fields.at(2), '2.5');
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pump();
      expect(find.textContaining('الطرد 1'), findsOneWidget);
      expect(find.text('2.50 كجم'), findsNWidgets(2));
      expect(find.text('1.80 كجم'), findsOneWidget);
      expect(find.text('6.80 كجم'), findsOneWidget);
      await tester.tap(find.text('تم ادخال الاوزان'));
      await tester.pumpAndSettle();
      expect(result?.totalWeightKg, 6.8);
      expect(result?.entries.map((e) => e.parcelId), [1, 2, 3]);
      expect(result?.entries.map((e) => e.weightKg), [2.5, 1.8, 2.5]);
    });

    testWidgets('no parcels: weights and verification explain, '
        'never a silent pass', (tester) async {
      final json = pickupTaskJson();
      json['parcels'] = const [];
      json['parcels_count'] = 0;
      final task = DeliveryTask.fromJson(json);
      await tester.pumpWidget(wrapScreen(ParcelWeightsScreen(task: task)));
      expect(find.textContaining('لا توجد طرود مسجلة'), findsOneWidget);
      final weightsButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('تم ادخال الاوزان'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(weightsButton.onPressed, isNull);

      await tester.pumpWidget(
        wrapScreen(
          ParcelVerificationScreen(task: task, initiallyVerified: const {}),
        ),
      );
      expect(find.textContaining('لا توجد طرود مسجلة'), findsOneWidget);
      final verifyButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('تم التحقق'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(verifyButton.onPressed, isNull);
    });

    testWidgets('verification screen shows parcel weights / لم يوزن بعد', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapScreen(
          ParcelVerificationScreen(
            task: deliveryTask(),
            initiallyVerified: const {},
          ),
        ),
      );
      expect(find.text('الوزن: 1.20 كجم'), findsOneWidget);
      await tester.pumpWidget(
        wrapScreen(
          ParcelVerificationScreen(
            task: pickupTask(),
            initiallyVerified: const {},
          ),
        ),
      );
      expect(find.text('الوزن: لم يوزن بعد'), findsNWidgets(3));
    });
  });

  group('stale merge guards', () {
    test('withFallbackFrom never overwrites weighed parcels', () {
      final weighedJson = weighedPickupTaskJson();
      final parcels = weighedJson['parcels'] as List;
      parcels[0]['weight'] = 2.5;
      parcels[1]['weight'] = 1.8;
      parcels[2]['weight'] = 2.5;
      final weighed = DeliveryTask.fromJson(weighedJson);
      final merged = pickupTask().withFallbackFrom(weighed);
      expect(merged.parcels.map((p) => p.weightKg), [2.5, 1.8, 2.5]);
      expect(merged.totalWeightKg, 6.8);
      expect(merged.totalPriceRial, 4500);
    });

    test(
      'store cache: a later unweighed copy cannot erase weight/price',
      () async {
        final store = await testTaskStore();
        await store.cacheTasks([weighedPickupTask()]);
        final staleJson = weighedPickupTaskJson();
        staleJson['total_weight'] = null;
        staleJson['total_price'] = null;
        staleJson['updated_at'] = '2026-12-28T12:00:00.000Z';
        await store.cacheTasks([DeliveryTask.fromJson(staleJson)]);
        final cached = store.cachedTasks.single;
        expect(cached.totalWeightKg, 6.8);
        expect(cached.totalPriceRial, 4500);
      },
    );

    testWidgets('details: stale detail response does not overwrite the '
        'weighed seed', (tester) async {
      final repo = FakeCourierRepository(tasks: [pickupTask()]);
      final store = await testTaskStore();
      await tester.pumpWidget(
        wrapScreen(
          DeliveryTaskDetailsScreen(
            task: weighedPickupTask(),
            repository: repo,
            store: store,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('6.80 كجم'), findsOneWidget);
      expect(find.text('4,500 ريال'), findsOneWidget);
    });
  });
}
