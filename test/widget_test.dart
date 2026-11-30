import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_delivery/app.dart';
import 'package:ydan_biad_delivery/core/di/injection.dart';
import 'package:ydan_biad_delivery/features/theme/theme_injection.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Injection.init();
    registerThemeDependencies(sl);
  });

  testWidgets('App boots into the delivery task details (ShipmentDelivery)',
      (tester) async {
    await tester.pumpWidget(const YdanBiadApp());
    await tester.pump();

    expect(find.text('تفاصيل طلب التسليم'), findsOneWidget);
    expect(find.text('#12525'), findsOneWidget);
    expect(find.text('بانتظار التسليم'), findsOneWidget);
    expect(find.text('عبدالله جعفر'), findsOneWidget);
    expect(find.text('بدء مهمة التوصيل'), findsOneWidget);
  });
}
