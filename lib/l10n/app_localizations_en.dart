// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get activeStatus => 'Active';

  @override
  String get addressSection => 'Address';

  @override
  String get appTitle => 'Ydan Biad for Couriers';

  @override
  String get assignedTasksTitle => 'Assigned tasks';

  @override
  String get branchHandoverCode => 'Branch handover confirmation code';

  @override
  String get branchHandoverHint =>
      'Give this code to the branch employee when you hand the shipment over to the branch';

  @override
  String get callButton => 'Call';

  @override
  String get cannotOpenLink => 'Could not open the link — copied it instead';

  @override
  String get phoneNotAvailable => 'Phone number not available yet';

  @override
  String get senderPhoneMissing =>
      'The sender\'s phone number is not in this task\'s data — contact the branch to get it';

  @override
  String get recipientPhoneMissing =>
      'The recipient\'s phone number is not in this task\'s data — contact the branch to get it';

  @override
  String get phoneNumberInvalid =>
      'This phone number is not valid, so it cannot be contacted — check the number or contact the branch';

  @override
  String get checkLocationHint =>
      'Please make sure you are at the correct location to continue';

  @override
  String get codeHint => 'Enter the code';

  @override
  String get codeLabel => 'Verification code';

  @override
  String get codeRequired => 'Enter the verification code';

  @override
  String get confirmButton => 'Confirm';

  @override
  String get confirmDeliveryAction => 'Confirm delivery';

  @override
  String get copiedToClipboard => 'Code copied';

  @override
  String get customerSection => 'Customer';

  @override
  String get deliverShipmentButton => 'Deliver shipment';

  @override
  String deliveredParcelsToRecipient(int count) {
    return '$count parcels delivered to the recipient';
  }

  @override
  String get deliveredSuccess =>
      'The shipment was delivered to the recipient successfully';

  @override
  String get deliveredTitle => 'Shipment delivery';

  @override
  String get deliveryAddressTitle => 'Delivery address';

  @override
  String get deliveryAppointment => 'Delivery appointment';

  @override
  String get deliveryCodeHint =>
      'Enter the verification code the recipient gives you when you hand them the shipment';

  @override
  String get deliveryCodeTitle => 'Delivery confirmation';

  @override
  String get deliveryFeeLabel => 'Home delivery fee';

  @override
  String get deliveryTab => 'Deliveries';

  @override
  String get detailsDeliveryTitle => 'Delivery request details';

  @override
  String get detailsPickupTitle => 'Pickup request details';

  @override
  String get emptyAssignedTasks => 'No tasks assigned to you';

  @override
  String get emptyDeliveryTasks =>
      'No delivery tasks are assigned to you right now';

  @override
  String get emptyNotifications => 'No notifications yet';

  @override
  String get emptyPickupTasks =>
      'No pickup tasks are assigned to you right now';

  @override
  String get favoritesEmpty => 'No favorite tasks yet';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get filterAll => 'All';

  @override
  String get filterCurrent => 'Current tasks';

  @override
  String get filterDone => 'Done';

  @override
  String get filterInProgress => 'In progress';

  @override
  String get filterNotDone => 'Not done';

  @override
  String get finalPrice => 'Final price';

  @override
  String get finishButton => 'Finish';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get homeCurrentTask => 'Current task';

  @override
  String get homeDoneTasks => 'Completed tasks';

  @override
  String get homeNoCurrentTask => 'No task in progress right now';

  @override
  String get homeRemainingTasks => 'Remaining tasks';

  @override
  String get homeTitle => 'Home';

  @override
  String get homeTotalTasks => 'Total tasks';

  @override
  String kgValue(String value) {
    return '$value kg';
  }

  @override
  String get languageLabel => 'Language';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get locationTitle => 'Location';

  @override
  String get loginButton => 'Log in';

  @override
  String get loginErrorNotActive =>
      'Your account is not activated yet. Contact the administration to activate it.';

  @override
  String get loginErrorNotCourier =>
      'This app is for couriers only. Your account is not a courier account.';

  @override
  String get loginSubtitle =>
      'Log in with your courier account to follow your tasks';

  @override
  String get loginTitle => 'Log in';

  @override
  String get logoutButton => 'Log out';

  @override
  String get mapTitle => 'Location on the map';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get nameLabel => 'Name';

  @override
  String get navAssignedTasks => 'Assigned tasks';

  @override
  String get navHome => 'Home';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navProfile => 'My account';

  @override
  String get navTasks => 'Tasks';

  @override
  String get nextButton => 'Next';

  @override
  String get noCoordinates => 'No coordinates are available for this address';

  @override
  String get notesLabel => 'Notes';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get orderStatus => 'Order status';

  @override
  String get parcelChemicals => 'Chemicals';

  @override
  String get parcelDescription => 'Description';

  @override
  String get parcelDetailsTitle => 'Parcel details';

  @override
  String get parcelFragile => 'Fragile';

  @override
  String get parcelItemCount => 'Items';

  @override
  String get parcelTypeBooks => 'Books';

  @override
  String get parcelTypeClothes => 'Clothes';

  @override
  String get parcelTypeCosmetics => 'Cosmetics';

  @override
  String get parcelTypeDocuments => 'Documents';

  @override
  String get parcelTypeElectronics => 'Electronics';

  @override
  String get parcelTypeFood => 'Food';

  @override
  String get parcelTypeFurniture => 'Furniture';

  @override
  String get parcelTypeLabel => 'Parcel type';

  @override
  String get parcelTypeMedicine => 'Medicine';

  @override
  String get parcelTypeOther => 'Other';

  @override
  String get parcelTypeParcel => 'Parcel';

  @override
  String get parcelTypeToys => 'Toys';

  @override
  String get parcelWeight => 'Weight';

  @override
  String parcelsCount(int count) {
    return '$count parcels';
  }

  @override
  String get parcelsCountLabel => 'Parcels count';

  @override
  String get parcelsDetails => 'Parcel details';

  @override
  String get parcelsSection => 'Parcels';

  @override
  String get passwordHint => 'Enter your password';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordRequired => 'Enter the password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get phoneCopied => 'Phone number copied';

  @override
  String get phoneHint => '7XX XXX XXX';

  @override
  String get phoneInvalid =>
      'Enter a valid Yemeni phone number starting with 7';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get phoneRequired => 'Enter the phone number';

  @override
  String get pickupAddressTitle => 'Pickup address';

  @override
  String get pickupAppointment => 'Pickup appointment';

  @override
  String get pickupCodeHint =>
      'Enter the verification code the sender gives you when you pick the shipment up from them';

  @override
  String get pickupCodeTitle => 'Pickup confirmation';

  @override
  String get pickupPersonLabel => 'Person at pickup';

  @override
  String get pickupTab => 'Pickups';

  @override
  String get priceNoteCustomer =>
      'This price will be shown to the customer in the app';

  @override
  String get pricingDetails => 'Pricing details';

  @override
  String get profileTitle => 'My account';

  @override
  String receivedParcelsFromSender(int count) {
    return '$count parcels received from the sender';
  }

  @override
  String get receivedStatusDone => 'Received from the customer';

  @override
  String get receivedSuccess => 'The shipment was received successfully';

  @override
  String get receivedTitle => 'Shipment pickup';

  @override
  String get receiverBranchLabel => 'Delivery branch';

  @override
  String get recipientLabel => 'Recipient';

  @override
  String get recipientSection => 'Recipient';

  @override
  String rialValue(String value) {
    return '$value YER';
  }

  @override
  String get roleCourier => 'Courier';

  @override
  String get routeLabel => 'Route';

  @override
  String get sameCodeNote =>
      'This is the same pickup code the sender gave you — give it to the branch employee when handing the shipment over';

  @override
  String get senderBranchLabel => 'Pickup branch';

  @override
  String get shipmentNumber => 'Shipment no.';

  @override
  String get shippingChargeLabel => 'Shipping charge (route + weight)';

  @override
  String get showOnMap => 'Show on map';

  @override
  String get showOnMapButton => 'Show on map';

  @override
  String get slotAfternoon => 'Afternoon';

  @override
  String get slotEvening => 'Evening';

  @override
  String get slotMorning => 'Morning';

  @override
  String get startDeliveryMission => 'Start delivery mission';

  @override
  String get startPickupMission => 'Start pickup mission';

  @override
  String get statusAwaitingPickup => 'Awaiting the pickup courier';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusAtDestinationBranch => 'At the delivery branch';

  @override
  String get statusAtSourceBranch => 'At the pickup branch';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusInTransit => 'On its way to the delivery branch';

  @override
  String get statusOnHold => 'On hold';

  @override
  String get statusToSourceBranch => 'On its way to the pickup branch';

  @override
  String get statusLabel => 'Status';

  @override
  String get statusOutForDelivery => 'On its way to the recipient';

  @override
  String get systemPriceTitle => 'System price';

  @override
  String get tasksTitle => 'My tasks';

  @override
  String get themeLabel => 'Appearance';

  @override
  String get totalLabel => 'Total';

  @override
  String get totalParcels => 'Total parcels';

  @override
  String get totalWeight => 'Total weight';

  @override
  String get verifiedButton => 'Verified';

  @override
  String verifiedCountOf(int done, int total) {
    return 'Verified $done of $total';
  }

  @override
  String get verifyAllDeclaredHint => 'Please verify all declared parcels';

  @override
  String get verifyAllParcelsHint => 'All parcels must be verified as present';

  @override
  String get verifyParcelsTitle => 'Parcel verification';

  @override
  String get viewOnMapButton => 'View location on the map';

  @override
  String get weighEachHint => 'Weigh each parcel and enter its actual weight';

  @override
  String get weightsDoneButton => 'Weights entered';

  @override
  String get weightsTitle => 'Parcel weights';

  @override
  String get whatsappButton => 'WhatsApp';

  @override
  String get forgotPasswordLink => 'Forgot your password?';

  @override
  String get forgotPasswordTitle => 'Recover password';

  @override
  String get forgotPasswordHint =>
      'Enter your phone number and we will text you a verification code to set a new password.';

  @override
  String get sendCodeButton => 'Send verification code';

  @override
  String get resetCodeSent =>
      'A verification code was sent to your phone. Enter it with your new password.';

  @override
  String get changePhoneNumber => 'Change number';

  @override
  String get smsCodeLabel => 'Verification code';

  @override
  String get smsCodeRequired => 'Enter the verification code sent to you';

  @override
  String get smsCodeInvalid =>
      'The verification code looks wrong, check the digits and try again';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get newPasswordRequired => 'Enter the new password';

  @override
  String get newPasswordTooShort =>
      'The new password must be at least 8 characters';

  @override
  String get confirmPasswordLabel => 'Confirm new password';

  @override
  String get confirmPasswordRequired => 'Confirm the new password';

  @override
  String get passwordsDoNotMatch => 'The passwords do not match';

  @override
  String get resetPasswordButton => 'Set new password';

  @override
  String get passwordResetSuccess =>
      'Your password was changed successfully. Sign in now with the new password.';

  @override
  String get resendCodeButton => 'Resend code';

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get changePasswordHint =>
      'Your personal data is managed by the administration and cannot be edited in the app, but you can change your own password.';

  @override
  String get currentPasswordLabel => 'Current password';

  @override
  String get currentPasswordRequired => 'Enter your current password';

  @override
  String get passwordSameAsCurrent =>
      'The new password must differ from the current one';

  @override
  String get changePasswordButton => 'Save new password';

  @override
  String get passwordChangedSuccess =>
      'Your password was changed successfully.';

  @override
  String get okButton => 'OK';

  @override
  String get notWeighedYet => 'Not weighed yet';

  @override
  String get priceNotCalculatedYet => 'Not calculated yet';

  @override
  String get notArrivedSenderBranchYet => 'Not handed over yet';

  @override
  String get receiverBranchUnknown => 'Not set yet';
}
