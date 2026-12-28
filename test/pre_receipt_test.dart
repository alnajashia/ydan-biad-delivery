import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/network/api_client.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/data/datasources/courier_remote_data_source.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/widgets/task_card.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations_ar.dart';

import 'fixtures.dart';

/// Records the last POST instead of hitting the network.
class _RecordingApiClient implements ApiClient {
  String? lastPath;
  Object? lastData;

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
    lastPath = path;
    lastData = data;
    return {
      'shipment': weighedPickupTaskJson(totalWeight: 6.8),
      'branch_confirmation_code': '1234',
    };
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
  group('pre-receipt model (no sender branch / weight / price)', () {
    test('nulls stay null and labels say so in Arabic', () {
      final task = pickupTask();
      final l10n = AppLocalizationsAr();
      expect(task.senderBranchLabelFor(l10n), 'لم تُسلَّم بعد');
      expect(task.totalWeightLabelFor(l10n), 'لم يوزن بعد');
      expect(task.totalPriceLabelFor(l10n), 'لم يحسب بعد');
      expect(task.routeLabelFor(l10n), 'فرع الاستلام: لم تُسلَّم بعد ← فرع التسليم: تعز');
      expect(task.parcels.first.weightLabelFor(l10n), 'لم يوزن بعد');
    });

    test('labeled route: known pickup branch, absent delivery branch', () {
      final l10n = AppLocalizationsAr();
      final known = pickupTaskJson();
      known['sender_branch'] = {'name': 'صنعاء - التحرير'};
      expect(
        DeliveryTask.fromJson(known).routeLabelFor(l10n),
        'فرع الاستلام: صنعاء - التحرير ← فرع التسليم: تعز',
      );
      final absent = pickupTaskJson();
      absent['receiver_branch'] = null;
      expect(
        DeliveryTask.fromJson(absent).routeLabelFor(l10n),
        'فرع الاستلام: لم تُسلَّم بعد ← فرع التسليم: غير محدد بعد',
      );
    });

    test('stale cached zeros are treated as not weighed / not calculated', () {
      final json = pickupTaskJson();
      json['total_weight'] = 0;
      json['total_price'] = 0;
      (json['parcels'] as List).first['weight'] = 0;
      final task = DeliveryTask.fromJson(json);
      final l10n = AppLocalizationsAr();
      expect(task.totalWeightKg, isNull);
      expect(task.parcels.first.weightKg, isNull);
      expect(task.totalWeightLabelFor(l10n), 'لم يوزن بعد');
      // A price without a weight is never shown.
      expect(task.totalPriceLabelFor(l10n), 'لم يحسب بعد');
    });

    test('verify-pickup sends the total actual_weight', () async {
      final client = _RecordingApiClient();
      final remote = CourierRemoteDataSource(client);
      final result = await remote.verifyPickup(
        12525,
        '1234',
        actualWeightKg: 6.8,
      );
      expect(client.lastPath, '/courier/tasks/12525/verify-pickup');
      expect(client.lastData, {'code': '1234', 'actual_weight': 6.8});
      // Response: real weight/price, sender branch still null.
      expect(result.task.totalWeightKg, 6.8);
      expect(result.task.totalPriceRial, 4500);
      expect(result.task.senderBranchName, isNull);
      expect(result.branchConfirmationCode, '1234');
    });

    test('verify-pickup without a weight sends no fabricated weight', () async {
      final client = _RecordingApiClient();
      final remote = CourierRemoteDataSource(client);
      await remote.verifyPickup(12525, '1234');
      expect(client.lastData, {'code': '1234'});
    });

    testWidgets('task card shows pending texts, never 0 kg / 0 rial', (
      tester,
    ) async {
      final store = await testTaskStore();
      await tester.pumpWidget(
        wrapScreen(
          Scaffold(
            body: TaskCard(
              task: pickupTask(),
              store: store,
              onTap: () {},
              onFavoriteChanged: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('لم يوزن بعد'), findsOneWidget);
      expect(find.text('لم يحسب بعد'), findsOneWidget);
      expect(find.text('فرع الاستلام: لم تُسلَّم بعد ← فرع التسليم: تعز'), findsOneWidget);
      expect(find.text('0.00 كجم'), findsNothing);
      expect(find.text('0 ريال'), findsNothing);
    });

    testWidgets('task details show pending branch/weight/price', (
      tester,
    ) async {
      final repo = FakeCourierRepository();
      await tester.pumpWidget(
        wrapScreen(
          DeliveryTaskDetailsScreen(task: pickupTask(), repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('لم تُسلَّم بعد'), findsWidgets);
      expect(find.text('لم يوزن بعد'), findsWidgets);
      expect(find.text('لم يحسب بعد'), findsOneWidget);
      expect(find.text('0.00 كجم'), findsNothing);
      expect(find.text('0 ريال'), findsNothing);
    });
  });
}
