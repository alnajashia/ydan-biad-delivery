import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/shipment_delivery.dart';

import 'fixtures.dart';

/// «رسوم التوصيل إلى المنزل» payer display (Ahmed, 2026-12-28):
/// amount from `home_delivery_fee`; «مدفوعة من المرسل» when the
/// sender prepaid, else the recipient pays on delivery.
void main() {
  test('parses home_delivery_fee amount + recipient payer', () {
    final task = DeliveryTask.fromJson({
      ...deliveryTaskJson(),
      'home_delivery_fee': 700,
      'delivery_fee': 700,
    });
    expect(task.deliveryFeeRial, 700);
    expect(task.homeDeliveryPrepaidBySender, isFalse);
    expect(
      task.homeDeliveryFeePayerLabel,
      '700 ريال — يدفعها المستلم عند الاستلام',
    );
  });

  test('prepaid by sender shows «مدفوعة من المرسل»', () {
    final task = DeliveryTask.fromJson({
      ...deliveryTaskJson(),
      'home_delivery_fee': 700,
      'home_delivery_prepaid_by_sender': true,
    });
    expect(task.homeDeliveryPrepaidBySender, isTrue);
    expect(task.homeDeliveryFeePayerLabel, '700 ريال — مدفوعة من المرسل');
    // Cache round-trip keeps fee + payer.
    final cached = DeliveryTask.fromJson(task.toJson());
    expect(cached.deliveryFeeRial, 700);
    expect(cached.homeDeliveryPrepaidBySender, isTrue);
  });

  test('no fee and not prepaid: no row, never مجاني/0', () {
    final task = DeliveryTask.fromJson({
      ...deliveryTaskJson(),
      'delivery_fee': null,
    });
    expect(task.deliveryFeeRial, isNull);
    expect(task.homeDeliveryFeePayerLabel, isNull);
  });

  test('breakdown carries payer from task and preview', () {
    final task = DeliveryTask.fromJson({
      ...deliveryTaskJson(),
      'home_delivery_fee': 700,
      'home_delivery_prepaid_by_sender': true,
    });
    final fromTask = calculatePriceBreakdown(task, 2);
    expect(fromTask.deliveryPriceRial, 700);
    expect(fromTask.homeDeliveryPrepaidBySender, isTrue);

    final fromPreview = priceBreakdownFromPreview(task, 2, {
      'shipment_price': 3000,
      'home_delivery_fee': 700,
      'home_delivery_prepaid_by_sender': true,
    });
    expect(fromPreview!.deliveryPriceRial, 700);
    expect(fromPreview.homeDeliveryPrepaidBySender, isTrue);
  });
}
