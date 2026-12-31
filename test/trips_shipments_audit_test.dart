import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/shipment_delivery.dart';

import 'fixtures.dart';

void main() {
  test('parcels_count 0 is unknown, never «0 طرد»', () {
    final task = DeliveryTask.fromJson({
      ...deliveryTaskJson(),
      'parcels': [],
      'parcels_count': 0,
    });
    expect(task.parcelsCount, isNull);
    expect(task.parcelCountKnown, isFalse);
  });

  test('prepaid fee amount parsed and labelled', () {
    final task = DeliveryTask.fromJson({
      ...deliveryTaskJson(),
      'sender_pays_home_delivery': true,
      'home_delivery_prepaid_fee': '700.00',
      'home_delivery_fee': 0,
    });
    expect(task.homeDeliveryPrepaidBySender, isTrue);
    expect(task.homeDeliveryPrepaidFeeRial, 700);
    expect(task.homeDeliveryFeePayerLabel, '700 ريال — مدفوعة من المرسل');
  });

  test('preview prepaid fee is not added twice to the total', () {
    final task = DeliveryTask.fromJson({
      ...deliveryTaskJson(),
      'sender_pays_home_delivery': true,
    });
    final breakdown = priceBreakdownFromPreview(task, 2, {
      'shipment_price': 1700,
      'weight_charge': 1000,
      'pickup_fee': 0,
      'home_delivery_prepaid_fee': 700,
      'sender_pays_home_delivery': true,
    })!;
    expect(breakdown.homeDeliveryPrepaidFeeRial, 700);
    expect(breakdown.totalRial, 1700);
  });

  test('custom parcel type name survives; trip number never raw id', () {
    final parcel = DeliveryParcel.fromJson({
      'id': 5,
      'type_code': 'custom_9',
      'type_name': 'أدوات طبية',
      'description': '',
      'item_count': 1,
    });
    expect(parcel.typeLabel, 'أدوات طبية');

    final trip = BranchTransferTripTask.fromJson({
      'id': 99,
      'status': 'scheduled',
      'shipments': [],
    });
    expect(trip.displayTripNumber, 'رمز الرحلة غير متوفر بعد');
    expect(trip.displayTripNumber, isNot(contains('99')));
  });
}
