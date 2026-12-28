import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/theme/app_theme.dart';
import 'package:ydan_biad_delivery/core/widgets/otp_code_field.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/verification_code_screen.dart';

import 'fixtures.dart';

Widget _host(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(20), child: child),
    ),
  );
}

void main() {
  group('OtpCodeField', () {
    testWidgets('renders one square box per digit, LTR in RTL', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          Directionality(
            textDirection: TextDirection.rtl,
            child: OtpCodeField(controller: controller),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        final box = find.byKey(ValueKey('otp-box-$i'));
        expect(box, findsOneWidget);
        final size = tester.getSize(box);
        expect(size.width, size.height, reason: 'box $i is square');
        if (i > 0) {
          expect(
            tester.getTopLeft(box).dx,
            greaterThan(
              tester.getTopLeft(find.byKey(ValueKey('otp-box-${i - 1}'))).dx,
            ),
            reason: 'code reads left-to-right even in RTL',
          );
        }
      }
    });

    testWidgets('typing advances, backspace deletes the last digit', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(OtpCodeField(controller: controller, autofocus: true)),
      );
      await tester.pump();
      await tester.enterText(find.byType(TextField), '1');
      await tester.pump();
      await tester.enterText(find.byType(TextField), '12');
      await tester.pump();
      expect(controller.text, '12');
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.text, '1');
      expect(find.text('2'), findsNothing);
    });

    testWidgets('paste fills every box, spaces/dashes/Arabic digits '
        'normalized, onCompleted fires once', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final completed = <String>[];
      await tester.pumpWidget(
        _host(OtpCodeField(controller: controller, onCompleted: completed.add)),
      );
      await tester.enterText(find.byType(TextField), '١٢٣-٤٥ ٦٧');
      await tester.pump();
      expect(controller.text, '123456');
      expect(completed, ['123456']);
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        expect(find.text(digit), findsOneWidget);
      }
    });

    testWidgets('renders in dark theme with error text', (tester) async {
      final controller = TextEditingController(text: '12');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          OtpCodeField(controller: controller, errorText: 'رمز غير صحيح'),
          brightness: Brightness.dark,
        ),
      );
      expect(find.text('رمز غير صحيح'), findsOneWidget);
      expect(find.byKey(const ValueKey('otp-box-5')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('VerificationCodeScreen OTP boxes', () {
    testWidgets('confirm grey until complete, then single-press with '
        'loading even on double tap', (tester) async {
      final gate = Completer<String?>();
      var calls = 0;
      String? submitted;
      await tester.pumpWidget(
        wrapScreen(
          VerificationCodeScreen(
            task: pickupTask(),
            isPickup: true,
            onSubmit: (code) {
              calls++;
              submitted = code;
              return gate.future;
            },
            successBuilder: (_) =>
                const Scaffold(body: Center(child: Text('DONE'))),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('otp-box-5')), findsOneWidget);

      ElevatedButton confirm() => tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('تأكيد'),
          matching: find.byType(ElevatedButton),
        ),
      );
      // Incomplete code: confirm is disabled (grey).
      expect(confirm().onPressed, isNull);

      await tester.enterText(find.byType(TextField), '12345');
      await tester.pump();
      expect(confirm().onPressed, isNull);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(confirm().onPressed, isNotNull);

      await tester.tap(find.text('تأكيد'));
      await tester.pump();
      // Loading spinner replaces the label and locks the button;
      // a second tap cannot submit again.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(calls, 1);
      expect(submitted, '123456');

      gate.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('DONE'), findsOneWidget);
      expect(calls, 1);
    });
  });
}
