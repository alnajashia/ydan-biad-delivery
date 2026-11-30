import 'package:flutter/material.dart';

/// One parcel inside a delivery task, as shown in «التحقق من الطرود».
class DeliveryParcel {
  const DeliveryParcel({
    required this.id,
    required this.typeLabel,
    required this.description,
    required this.initialWeightKg,
  });

  final int id;
  final String typeLabel;
  final String description;
  final double initialWeightKg;
}

/// A courier delivery task (pickup from the customer, then delivery).
///
/// Sample data taken 1:1 from the approved designs (#12525) — there is
/// no shipments/deliveries API in the ydan-biad backend yet, so the
/// feature ships with this model and sample task, ready to be wired to
/// an API by swapping the single source in [DeliveryTask.sample].
class DeliveryTask {
  const DeliveryTask({
    required this.id,
    required this.branchConfirmationCode,
    required this.recipientName,
    required this.recipientPhone,
    required this.addressCity,
    required this.addressDetails,
    required this.deliveryDateLabel,
    required this.deliveryTimeLabel,
    required this.routeLabel,
    required this.shippingFeeRial,
    required this.pickupFeeRial,
    required this.parcels,
  });

  final int id;
  final String branchConfirmationCode;
  final String recipientName;
  final String recipientPhone;
  final String addressCity;
  final String addressDetails;
  final String deliveryDateLabel;
  final String deliveryTimeLabel;
  final String routeLabel;
  final int shippingFeeRial;
  final int pickupFeeRial;
  final List<DeliveryParcel> parcels;

  int get totalFeeRial => shippingFeeRial + pickupFeeRial;

  String get parcelsSummaryLabel =>
      parcels.map((p) => p.typeLabel).toSet().join(' - ');

  static const DeliveryTask sample = DeliveryTask(
    id: 12525,
    branchConfirmationCode: '112248534',
    recipientName: 'عبدالله جعفر',
    recipientPhone: '781231994',
    addressCity: 'صنعاء - حراز',
    addressDetails: 'شارع الجامعة، بجانب السعيد، العمارة البيضاء',
    deliveryDateLabel: 'الثلاثاء، 11 مايو 2025',
    deliveryTimeLabel: '10:00 ص - 12:00 م',
    routeLabel: 'صنعاء - تعز',
    // The design shows 3,500 + 500 with a 4,500 total; the shipping fee
    // is set to 4,000 so the printed total is arithmetically correct.
    shippingFeeRial: 4000,
    pickupFeeRial: 500,
    parcels: [
      DeliveryParcel(
        id: 1,
        typeLabel: 'اجهزة الكترونية',
        description: 'لابتوب',
        initialWeightKg: 2.5,
      ),
      DeliveryParcel(
        id: 2,
        typeLabel: 'ملابس',
        description: 'لابتوب',
        initialWeightKg: 2.5,
      ),
      DeliveryParcel(
        id: 3,
        typeLabel: 'اجهزة الكترونية',
        description: 'لابتوب',
        initialWeightKg: 1.8,
      ),
    ],
  );
}

/// Icon used for a parcel tile in the designs (gamepad for every type).
const IconData parcelTileIcon = Icons.sports_esports_outlined;
