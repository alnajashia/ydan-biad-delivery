import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/widgets/app_text_field.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

bool _isObscured(WidgetTester tester) {
  final field = tester.widget<TextField>(find.byType(TextField));
  return field.obscureText;
}

void main() {
  testWidgets('password field starts hidden and the eye toggles it', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'secret123');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(
        AppTextField(
          label: 'كلمة المرور',
          controller: controller,
          obscureText: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Hidden by default, eye-off shown.
    expect(_isObscured(tester), isTrue);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    expect(find.byIcon(Icons.visibility), findsNothing);

    // Tap the eye → text revealed.
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pumpAndSettle();
    expect(_isObscured(tester), isFalse);
    expect(find.byIcon(Icons.visibility), findsOneWidget);

    // Tap again → hidden again.
    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pumpAndSettle();
    expect(_isObscured(tester), isTrue);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
  });

  testWidgets('plain field has no eye toggle', (tester) async {
    await tester.pumpWidget(_wrap(const AppTextField(label: 'رقم الهاتف')));
    await tester.pumpAndSettle();

    expect(_isObscured(tester), isFalse);
    expect(find.byIcon(Icons.visibility), findsNothing);
    expect(find.byIcon(Icons.visibility_off), findsNothing);
  });
}
