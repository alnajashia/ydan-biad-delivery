/// Mirrors of the backend's PHP enums (app/Features/Users/Domain/Enums)
/// with their exact string values and Arabic display labels.
enum Gender {
  male('male', 'ذكر'),
  female('female', 'إنثى');

  const Gender(this.value, this.label);
  final String value;
  final String label;

  static Gender? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

enum IdentityType {
  nationalId('national_id', 'بطاقة شخصية'),
  passport('passport', 'جواز سفر');

  const IdentityType(this.value, this.label);
  final String value;
  final String label;

  static IdentityType? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

enum UserRole {
  admin('admin', 'مدير'),
  employee('employee', 'موظف'),
  customer('customer', 'عميل'),
  courier('courier', 'موصّل'),
  driver('driver', 'سائق');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  static UserRole? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

enum UserStatus {
  active('active', 'مفعّل'),
  inactive('inactive', 'غير مفعّل'),
  suspended('suspended', 'موقوف');

  const UserStatus(this.value, this.label);
  final String value;
  final String label;

  static UserStatus? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;

  bool get isActive => this == UserStatus.active;
}

/// Mirror of the backend's `ShipmentStatus` enum
/// (app/Features/Customers/Domain/Enums) with Arabic display labels.
enum ShipmentStatus {
  pending('pending', 'قيد الانتظار'),
  withPickupCourier('with_pickup_courier', 'عند الموصل (مدينة المرسل)'),
  inTransit('in_transit', 'قيد النقل'),
  atBranch('at_branch', 'في الفرع'),
  inWarehouse('in_warehouse', 'في المستودع'),
  outForDelivery('out_for_delivery', 'خرجت للتوصيل'),
  arrivedAtDestinationBranch(
    'arrived_at_destination_branch',
    'وصلت إلى فرع الوجهة',
  ),
  awaitingDelivery('awaiting_delivery', 'بانتظار التسليم'),
  delivered('delivered', 'تم التسليم'),
  rejected('rejected', 'مرفوضة'),
  cancelled('cancelled', 'ملغاة');

  const ShipmentStatus(this.value, this.label);
  final String value;
  final String label;

  static ShipmentStatus? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// Mirror of the backend's `CourierTaskKind` enum: which leg of the
/// journey a shipment on the courier's list belongs to.
enum CourierTaskKind {
  pickup('pickup'),
  delivery('delivery');

  const CourierTaskKind(this.value);
  final String value;

  static CourierTaskKind? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// The courier's own task states, in the owner's words (برومبت
/// الموصّل): «غير منجزة، منجزة، قيد الإنجاز».
///
/// The backend has no task-state field (spec §4 gap D): a task's
/// state is derived from its shipment status plus the courier's
/// local progress — «قيد الإنجاز» starts when the courier taps
/// «بدء مهمة الاستلام/التوصيل» and is stored on-device; «منجزة»
/// is the pickup/delivery verification succeeding.
enum CourierTaskState {
  notDone('not_done', 'غير منجزة'),
  inProgress('in_progress', 'قيد الإنجاز'),
  done('done', 'منجزة');

  const CourierTaskState(this.value, this.label);
  final String value;
  final String label;

  static CourierTaskState? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// Maps a backend [ShipmentStatus] to the courier's task state.
///
/// A shipment the courier has already collected
/// (`with_pickup_courier`, set by verify-pickup) or delivered is
/// done; every status the backend still lists for the courier is
/// an open task. [inProgress] is the local override: the courier
/// started this task on this device.
CourierTaskState courierTaskStateFor(
  ShipmentStatus status, {
  bool inProgress = false,
  bool completed = false,
}) {
  if (completed) return CourierTaskState.done;
  return switch (status) {
    ShipmentStatus.withPickupCourier || ShipmentStatus.delivered =>
      CourierTaskState.done,
    _ => inProgress ? CourierTaskState.inProgress : CourierTaskState.notDone,
  };
}

/// Whether the backend still lists a shipment as one of the
/// courier's current tasks (its `GET /courier/tasks` query only
/// returns pending pickups and arrived/awaiting/out-for-delivery
/// deliveries — anything else has left the current list).
bool isCurrentTaskStatus(ShipmentStatus status) => switch (status) {
  ShipmentStatus.pending ||
  ShipmentStatus.arrivedAtDestinationBranch ||
  ShipmentStatus.awaitingDelivery ||
  ShipmentStatus.outForDelivery => true,
  _ => false,
};
