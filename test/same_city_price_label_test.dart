import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/shipment_price_breakdown.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/system_price_screen.dart';

import 'fixtures.dart';

/// Same-city flat pricing (Ahmed, 2026-12-27): the fixed intra-city
/// amount must read «أجرة النقل داخل المدينة», never «أجرة الوزن» —
/// it is not multiplied by weight. Per-kg pricing keeps its label.
void main() {
  testWidgets('flat intra-city preview labels the fixed amount', (
    tester,
  ) async {
    final breakdown = priceBreakdownFromPreview(pickupTask(), 2.5, {
      'shipment_price': 700,
      'total_price': 700,
      'delivery_price': null,
      'price_per_kg': null,
      'weight_charge': 700,
      'pickup_fee': 0,
      'pricing_mode': 'flat_intra_city',
      'flat_charge': 700,
    })!;
    await tester.pumpWidget(
      wrapScreen(Scaffold(body: PriceBreakdownCard(breakdown: breakdown))),
    );
    expect(find.text('أجرة النقل داخل المدينة'), findsOneWidget);
    expect(find.text('أجرة الوزن'), findsNothing);
    expect(find.text('سعر الكيلو'), findsNothing);
  });

  testWidgets('per-kg preview keeps the weight-charge label', (tester) async {
    final breakdown = priceBreakdownFromPreview(pickupTask(), 2.5, {
      'shipment_price': 1250,
      'total_price': 1250,
      'delivery_price': null,
      'price_per_kg': 500,
      'weight_charge': 1250,
      'pickup_fee': 0,
      'pricing_mode': 'per_kg',
      'flat_charge': null,
    })!;
    await tester.pumpWidget(
      wrapScreen(Scaffold(body: PriceBreakdownCard(breakdown: breakdown))),
    );
    expect(find.text('أجرة الوزن'), findsOneWidget);
    expect(find.text('أجرة النقل داخل المدينة'), findsNothing);
  });
}
