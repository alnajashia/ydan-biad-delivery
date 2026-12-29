import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_delivery/core/utils/formatters.dart';
import 'package:ydan_biad_delivery/l10n/app_localizations.dart';

void main() {
  group('Formatters Arabic count labels (1 singular / 2 dual / 3+ plural)', () {
    test('shipments', () {
      expect(Formatters.shipments(0), '0 شحنات');
      expect(Formatters.shipments(1), 'شحنة واحدة');
      expect(Formatters.shipments(2), 'شحنتان');
      expect(Formatters.shipments(3), '3 شحنات');
      expect(Formatters.shipments(11), '11 شحنات');
    });

    test('tasks', () {
      expect(Formatters.tasks(1), 'مهمة واحدة');
      expect(Formatters.tasks(2), 'مهمتان');
      expect(Formatters.tasks(3), '3 مهام');
    });

    test('parcels', () {
      expect(Formatters.parcels(1), 'طرد واحد');
      expect(Formatters.parcels(2), 'طردان');
      expect(Formatters.parcels(3), '3 طرود');
    });

    test('trips', () {
      expect(Formatters.trips(1), 'رحلة واحدة');
      expect(Formatters.trips(2), 'رحلتان');
      expect(Formatters.trips(3), '3 رحلات');
    });

    test('notifications', () {
      expect(Formatters.notifications(1), 'إشعار واحد');
      expect(Formatters.notifications(2), 'إشعاران');
      expect(Formatters.notifications(3), '3 إشعارات');
    });

    test('vehicles', () {
      expect(Formatters.vehicles(0), '0 مركبات');
      expect(Formatters.vehicles(1), 'مركبة واحدة');
      expect(Formatters.vehicles(2), 'مركبتان');
      expect(Formatters.vehicles(3), '3 مركبات');
    });

    test('arabicCount accusative forms for embedded labels', () {
      String received(int n) => Formatters.arabicCount(
        n,
        one: 'طرد واحد',
        two: 'طردين',
        plural: 'طرود',
      );
      expect(received(1), 'طرد واحد');
      expect(received(2), 'طردين');
      expect(received(3), '3 طرود');
    });

    test('arabicCount many form keeps singular at 11+ for time units', () {
      String minutes(int n) => Formatters.arabicCount(
        n,
        one: 'دقيقة واحدة',
        two: 'دقيقتين',
        plural: 'دقائق',
        many: 'دقيقة',
      );
      expect(minutes(1), 'دقيقة واحدة');
      expect(minutes(2), 'دقيقتين');
      expect(minutes(3), '3 دقائق');
      expect(minutes(10), '10 دقائق');
      expect(minutes(11), '11 دقيقة');
    });
  });

  group('l10n parcel count labels', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));

    test('Arabic singular / dual / plural', () {
      expect(ar.parcelsCount(1), 'طرد واحد');
      expect(ar.parcelsCount(2), 'طردان');
      expect(ar.parcelsCount(3), '3 طرود');
      expect(ar.deliveredParcelsToRecipient(1), 'تم تسليم طرد واحد للمستلم');
      expect(ar.deliveredParcelsToRecipient(2), 'تم تسليم طردين للمستلم');
      expect(ar.deliveredParcelsToRecipient(3), 'تم تسليم 3 طرود للمستلم');
      expect(ar.receivedParcelsFromSender(1), 'تم استلام طرد واحد من المرسل');
      expect(ar.receivedParcelsFromSender(2), 'تم استلام طردين من المرسل');
      expect(ar.receivedParcelsFromSender(3), 'تم استلام 3 طرود من المرسل');
    });

    test('English singular / plural unchanged in meaning', () {
      expect(en.parcelsCount(1), '1 parcel');
      expect(en.parcelsCount(3), '3 parcels');
      expect(
        en.deliveredParcelsToRecipient(1),
        '1 parcel delivered to the recipient',
      );
      expect(
        en.receivedParcelsFromSender(3),
        '3 parcels received from the sender',
      );
    });
  });
}
