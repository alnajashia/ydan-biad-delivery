import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/utils/phone_normalizer.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/domain/entities/delivery_task.dart';
import 'package:ydan_biad_delivery/features/shipment_delivery/presentation/screens/delivery_task_details_screen.dart';

import 'fixtures.dart';

void main() {
  group('normalizeInternationalPhone', () {
    test('Yemeni local 7xxxxxxxx gains the 967 country code', () {
      expect(normalizeInternationalPhone('777123456'), '967777123456');
    });

    test('Yemeni trunk form 07xxxxxxxx drops the 0, gains 967', () {
      expect(normalizeInternationalPhone('0777123456'), '967777123456');
    });

    test('+967 form is kept as digits only', () {
      expect(normalizeInternationalPhone('+967777123456'), '967777123456');
      expect(normalizeInternationalPhone('+967 777 123 456'), '967777123456');
      expect(normalizeInternationalPhone('+967-0777-123-456'), '967777123456');
    });

    test('00967 international prefix is normalized', () {
      expect(normalizeInternationalPhone('00967777123456'), '967777123456');
      expect(normalizeInternationalPhone('00 967 777 123 456'), '967777123456');
    });

    test('spaces, dashes and parentheses are stripped', () {
      expect(normalizeInternationalPhone('777 123 456'), '967777123456');
      expect(normalizeInternationalPhone('(777) 123-456'), '967777123456');
      expect(normalizeInternationalPhone(' 0777 123 456 '), '967777123456');
    });

    test('Arabic-Indic digits are understood, not stripped', () {
      expect(normalizeInternationalPhone('٧٧٧١٢٣٤٥٦'), '967777123456');
    });

    test('empty and missing numbers are null', () {
      expect(normalizeInternationalPhone(null), isNull);
      expect(normalizeInternationalPhone(''), isNull);
      expect(normalizeInternationalPhone('   '), isNull);
      expect(normalizeInternationalPhone('+'), isNull);
    });

    test('short or invalid numbers are null', () {
      expect(normalizeInternationalPhone('12345'), isNull);
      expect(normalizeInternationalPhone('777123'), isNull);
      // 9 digits not starting with 7 is not a Yemeni mobile.
      expect(normalizeInternationalPhone('123456789'), isNull);
      // A Yemeni landline-style number cannot have WhatsApp.
      expect(normalizeInternationalPhone('+9671234567'), isNull);
      // Over-long.
      expect(normalizeInternationalPhone('9677771234567890'), isNull);
    });

    test('a full non-Yemeni international number is kept as-is', () {
      expect(normalizeInternationalPhone('+966512345678'), '966512345678');
      expect(normalizeInternationalPhone('00966512345678'), '966512345678');
      expect(normalizeInternationalPhone('+201012345678'), '201012345678');
    });
  });

  group('WhatsApp / dialer URIs', () {
    test('wa.me link carries the normalized digits', () {
      expect(
        whatsAppWebUri('0777 123 456').toString(),
        'https://wa.me/967777123456',
      );
    });

    test('app deep link carries the normalized digits', () {
      expect(
        whatsAppAppUri('+967777123456').toString(),
        'whatsapp://send?phone=967777123456',
      );
    });

    test('dialer URI carries + and the normalized digits', () {
      expect(dialerUri('777123456').toString(), 'tel:+967777123456');
    });

    test('missing/invalid numbers build no link at all', () {
      expect(whatsAppWebUri(''), isNull);
      expect(whatsAppAppUri(null), isNull);
      expect(dialerUri('123'), isNull);
    });
  });

  group('task contact party', () {
    test('pickup contacts the sender, never the recipient', () {
      final task = pickupTask();
      expect(task.senderPhone, '711222333');
      expect(task.contactPhone, '711222333');
      expect(task.contactPhone, isNot(task.recipientPhone));
      expect(task.contactName, 'عبدالله جعفر');
    });

    test('delivery contacts the recipient', () {
      final task = DeliveryTask.fromJson(deliveryTaskJson());
      expect(task.contactPhone, '777987654');
      expect(task.contactName, 'عبدالله جعفر');
    });

    test('pickup without sender_phone has no contact number', () {
      final json = pickupTaskJson()..remove('sender_phone');
      final task = DeliveryTask.fromJson(json);
      // Empty — the UI must say so, not fall back to the recipient.
      expect(task.contactPhone, isEmpty);
    });

    test('nested customer shape still yields the sender number', () {
      final json = pickupTaskJson()
        ..remove('sender_phone')
        ..remove('sender_name')
        ..['customer'] = {
          'user': {'full_name': 'عبدالله جعفر', 'phone': '711222333'},
        };
      final task = DeliveryTask.fromJson(json);
      expect(task.senderPhone, '711222333');
      expect(task.contactPhone, '711222333');
    });

    test('sender survives the on-device cache round-trip', () {
      final cached = DeliveryTask.fromJson(pickupTask().toJson());
      expect(cached.senderName, 'عبدالله جعفر');
      expect(cached.senderPhone, '711222333');
      expect(cached.contactPhone, '711222333');
    });
  });

  group('task details contact card', () {
    testWidgets('pickup shows the sender number, not the recipient', (
      tester,
    ) async {
      final repo = FakeCourierRepository();
      await tester.pumpWidget(
        wrapScreen(
          DeliveryTaskDetailsScreen(task: pickupTask(), repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('711222333'), findsOneWidget);
      expect(find.text('777123456'), findsNothing);
    });

    testWidgets('pickup without a sender number explains instead of opening '
        'the recipient chat', (tester) async {
      final json = pickupTaskJson()..remove('sender_phone');
      final task = DeliveryTask.fromJson(json);
      final repo = FakeCourierRepository(tasks: [task]);
      await tester.pumpWidget(
        wrapScreen(DeliveryTaskDetailsScreen(task: task, repository: repo)),
      );
      await tester.pumpAndSettle();

      expect(find.text('رقم الهاتف غير متوفر بعد'), findsOneWidget);
      expect(find.text('777123456'), findsNothing);

      await tester.ensureVisible(find.text('واتساب'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('واتساب'));
      await tester.pumpAndSettle();
      expect(find.textContaining('رقم هاتف المرسل غير متوفر'), findsOneWidget);
    });
  });
}
