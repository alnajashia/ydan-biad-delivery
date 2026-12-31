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
  awaitingPickup('awaiting_pickup', 'عند المرسل'),
  toSourceBranch('to_source_branch', 'في طريقها إلى فرع الإرسال'),
  atSourceBranch('at_source_branch', 'في فرع الإرسال'),
  inTransit('in_transit', 'في طريقها إلى فرع التسليم'),
  atDestinationBranch('at_destination_branch', 'في فرع التسليم'),
  outForDelivery('out_for_delivery', 'في طريقها إلى المستلم'),
  delivered('delivered', 'تم التسليم'),
  cancelled('cancelled', 'ملغاة'),
  onHold('on_hold', 'معلقة');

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
  delivery('delivery'),
  branchTransferTrip('branch_transfer_trip');

  const CourierTaskKind(this.value);
  final String value;

  static CourierTaskKind? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// The courier's own task states, in the owner's words (برومبت
/// الموصّل): «لم تُنجز، منجزة، قيد الإنجاز».
///
/// The backend has no task-state field (spec §4 gap D): a task's
/// state is derived from its shipment status plus the courier's
/// local progress — «قيد الإنجاز» starts when the courier taps
/// «بدء مهمة الاستلام/التوصيل» and is stored on-device; «منجزة»
/// is the pickup/delivery verification succeeding.
enum CourierTaskState {
  notDone('not_done', 'لم تُنجز'),
  inProgress('in_progress', 'قيد الإنجاز'),
  onHold('on_hold', 'معلقة'),
  done('done', 'منجزة');

  const CourierTaskState(this.value, this.label);
  final String value;
  final String label;

  static CourierTaskState? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// Maps a backend [ShipmentStatus] to the courier's task state.
///
/// Shipment status is the truth (Ahmed, 2026-12-27): a pickup the
/// courier collected (`to_source_branch`) is still «قيد الإنجاز» —
/// it is in his custody until the branch employee confirms receipt
/// with the code he gives them, so it is NEVER «منجزة» while the
/// backend still lists it for him. It becomes done only once the
/// branch receipt is confirmed: the status moved to
/// `at_source_branch` or later, or the task left his live list
/// ([leftLiveList]) after being in his custody. A delivery is done
/// only when `delivered`. The local [completed] flag (set by older
/// versions at pickup confirmation) never overrides a live status;
/// it only counts for a task that already left the live list.
CourierTaskState courierTaskStateFor(
  ShipmentStatus status, {
  bool inProgress = false,
  bool completed = false,
  bool leftLiveList = false,
}) {
  // «معلقة» is its own state whatever the local progress says;
  // it leaves only by «استئناف» back to `previous_status`.
  if (status == ShipmentStatus.onHold) return CourierTaskState.onHold;
  if (leftLiveList && completed) return CourierTaskState.done;
  return switch (status) {
    ShipmentStatus.awaitingPickup || ShipmentStatus.atDestinationBranch =>
      inProgress ? CourierTaskState.inProgress : CourierTaskState.notDone,
    // In the courier's custody on the way to the branch: in
    // progress until branch receipt removes it from his list.
    ShipmentStatus.toSourceBranch =>
      leftLiveList ? CourierTaskState.done : CourierTaskState.inProgress,
    ShipmentStatus.outForDelivery => CourierTaskState.inProgress,
    // Branch receipt confirmed (or beyond) / delivered / cancelled.
    ShipmentStatus.atSourceBranch ||
    ShipmentStatus.inTransit ||
    ShipmentStatus.delivered ||
    ShipmentStatus.cancelled => CourierTaskState.done,
    // Handled above; kept so the switch stays exhaustive.
    ShipmentStatus.onHold => CourierTaskState.onHold,
  };
}

/// Whether the backend still lists a shipment as one of the
/// courier's current tasks (its `GET /courier/tasks` query returns
/// awaiting-pickup and to-source-branch pickups — the latter until
/// the branch confirms receipt — plus at-destination-branch /
/// out-for-delivery deliveries; anything else has left the list).
bool isCurrentTaskStatus(ShipmentStatus status) => switch (status) {
  ShipmentStatus.awaitingPickup ||
  ShipmentStatus.toSourceBranch ||
  ShipmentStatus.atDestinationBranch ||
  ShipmentStatus.outForDelivery ||
  // A held task stays the carrier's current task so he can
  // resume it; it is never done by absence.
  ShipmentStatus.onHold => true,
  _ => false,
};
