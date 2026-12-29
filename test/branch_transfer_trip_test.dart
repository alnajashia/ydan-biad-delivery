import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/branch_transfer_trip_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/transfer_trip_details_screen.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/widgets/transfer_trip_card.dart';

import 'fixtures.dart';

/// Ahmed 2026-12-28: intra-city branch-to-branch transfer trip for
/// the courier — keeper custody both ends, code to destination
/// keeper, «قيد الإنجاز» until he confirms, summary on reopen.
Map<String, dynamic> tripJson({String status = 'in_progress'}) => {
  'id': 7,
  'trip_number': 'TRF-000007',
  'kind': 'branch_transfer_trip',
  'status': status,
  'source_branch': {'name': 'فرع السبعين', 'address_details': 'شارع الستين'},
  'destination_branch': {
    'name': 'فرع التحرير',
    'address_details': 'باب اليمن',
    'phone': null,
  },
  'shipments_count': 2,
  'shipments': [
    {
      'tracking_number': 'YD-100',
      'recipient_name': 'سالم',
      'total_weight': 2.5,
      'parcels_count': 1,
    },
    {
      'tracking_number': 'YD-101',
      'recipient_name': 'عمر',
      'total_weight': 1.0,
      'parcels_count': 2,
    },
  ],
  if (status == 'in_progress') 'transfer_code': '482913',
};

void main() {
  test('transfer trip parses branches, shipments and code', () {
    final trip = BranchTransferTripTask.fromJson(tripJson());
    expect(trip.isInProgress, isTrue);
    expect(trip.sourceBranchName, 'فرع السبعين');
    expect(trip.destinationBranchName, 'فرع التحرير');
    expect(trip.shipmentCount, 2);
    expect(trip.shipments.first.trackingNumber, 'YD-100');
    expect(trip.transferCode, '482913');
  });

  test('scheduled trip has no code before keeper handover', () {
    final trip = BranchTransferTripTask.fromJson(tripJson(status: 'scheduled'));
    expect(trip.isInProgress, isFalse);
    expect(trip.transferCode, isNull);
  });

  testWidgets('card shows route, count and قيد الإنجاز', (tester) async {
    final trip = BranchTransferTripTask.fromJson(tripJson());
    await tester.pumpWidget(
      wrapScreen(
        Scaffold(
          body: TransferTripCard(trip: trip, onTap: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('رحلة نقل بين فرعين'), findsOneWidget);
    expect(find.textContaining('فرع الاستلام: فرع السبعين'), findsOneWidget);
    expect(find.textContaining('فرع التسليم: فرع التحرير'), findsOneWidget);
    expect(find.text('قيد الإنجاز'), findsOneWidget);
    expect(find.textContaining('شحنتان'), findsOneWidget);
  });

  testWidgets('details summary shows keeper code and shipments', (
    tester,
  ) async {
    final trip = BranchTransferTripTask.fromJson(tripJson());
    await tester.pumpWidget(wrapScreen(TransferTripDetailsScreen(trip: trip)));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('رمز الرحلة الذي تعطيه لأمين مخزن فرع التسليم'),
      findsOneWidget,
    );
    expect(find.text('482913'), findsOneWidget);
    expect(find.text('YD-100'), findsOneWidget);
    expect(find.textContaining('قيد الإنجاز'), findsOneWidget);
  });
}
