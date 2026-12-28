// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get activeStatus => 'مفعّل';

  @override
  String get addressSection => 'العنوان';

  @override
  String get appTitle => 'يد بيد للموصلين';

  @override
  String get assignedTasksTitle => 'المهام المسندة';

  @override
  String get branchHandoverCode => 'رمز تأكيد التسليم للفرع';

  @override
  String get branchHandoverHint =>
      'اعط هذا الرمز لموظف الفرع عند تسليم الشحنة للفرع للتأكيد انك قمت بتسليم الشحنة';

  @override
  String get callButton => 'اتصال';

  @override
  String get cannotOpenLink => 'تعذر فتح الرابط — تم نسخه بدلاً من ذلك';

  @override
  String get phoneNotAvailable => 'رقم الهاتف غير متوفر بعد';

  @override
  String get senderPhoneMissing =>
      'رقم هاتف المرسل غير متوفر في بيانات هذه المهمة — تواصل مع الفرع للحصول عليه';

  @override
  String get recipientPhoneMissing =>
      'رقم هاتف المستلم غير متوفر في بيانات هذه المهمة — تواصل مع الفرع للحصول عليه';

  @override
  String get phoneNumberInvalid =>
      'رقم الهاتف غير صحيح، لا يمكن التواصل به — تحقق من الرقم أو تواصل مع الفرع';

  @override
  String get checkLocationHint =>
      'يرجى التأكد من انك في الموقع الصحيح للمتابعة';

  @override
  String get codeHint => 'أدخل الرمز';

  @override
  String get codeLabel => 'رمز التحقق';

  @override
  String get codeRequired => 'أدخل رمز التحقق';

  @override
  String get confirmButton => 'تأكيد';

  @override
  String get confirmDeliveryAction => 'تأكيد التسليم';

  @override
  String get copiedToClipboard => 'تم نسخ الرمز';

  @override
  String get customerSection => 'بيانات العميل';

  @override
  String get deliverShipmentButton => 'تسليم الشحنة';

  @override
  String deliveredParcelsToRecipient(int count) {
    return 'تم تسليم $count طرود للمستلم';
  }

  @override
  String get deliveredSuccess => 'تم تسليم الشحنة للمستلم بنجاح';

  @override
  String get deliveredTitle => 'تسليم الشحنة';

  @override
  String get deliveryAddressTitle => 'عنوان التسليم';

  @override
  String get deliveryAppointment => 'موعد التسليم';

  @override
  String get deliveryCodeHint =>
      'أدخل رمز التحقق الذي يعطيه لك المستلم عند تسليم الشحنة إليه';

  @override
  String get deliveryCodeTitle => 'تأكيد التسليم';

  @override
  String get deliveryFeeLabel => 'رسوم التوصيل للمنزل';

  @override
  String get deliveryTab => 'توصيل للمستلم';

  @override
  String get detailsDeliveryTitle => 'تفاصيل طلب التسليم';

  @override
  String get detailsPickupTitle => 'تفاصيل طلب الاستلام';

  @override
  String get emptyAssignedTasks => 'لا توجد مهام مسندة إليك';

  @override
  String get emptyDeliveryTasks => 'لا توجد مهام توصيل مسندة إليك حالياً';

  @override
  String get emptyNotifications => 'لا توجد إشعارات حالياً';

  @override
  String get emptyPickupTasks => 'لا توجد مهام استلام مسندة إليك حالياً';

  @override
  String get favoritesEmpty => 'لا توجد مهام مفضلة بعد';

  @override
  String get favoritesTitle => 'المفضلة';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterCurrent => 'المهام الحالية';

  @override
  String get filterDone => 'منجزة';

  @override
  String get filterInProgress => 'قيد الإنجاز';

  @override
  String get filterNotDone => 'غير منجزة';

  @override
  String get finalPrice => 'السعر النهائي';

  @override
  String get finishButton => 'انهاء';

  @override
  String get genericError => 'حدث خطأ غير متوقع. حاول مرة أخرى.';

  @override
  String get homeCurrentTask => 'المهمة الحالية';

  @override
  String get homeDoneTasks => 'المهام المنجزة';

  @override
  String get homeNoCurrentTask => 'لا توجد مهمة تعمل عليها حالياً';

  @override
  String get homeRemainingTasks => 'المهام المتبقية';

  @override
  String get homeTitle => 'الرئيسية';

  @override
  String get homeTotalTasks => 'إجمالي المهام';

  @override
  String kgValue(String value) {
    return '$value كجم';
  }

  @override
  String get languageLabel => 'اللغة';

  @override
  String get linkCopied => 'تم نسخ الرابط';

  @override
  String get locationTitle => 'الموقع';

  @override
  String get loginButton => 'تسجيل الدخول';

  @override
  String get loginErrorNotActive =>
      'حسابك غير مفعّل بعد. تواصل مع الإدارة لتفعيل الحساب.';

  @override
  String get loginErrorNotCourier =>
      'هذا التطبيق مخصص للموصّلين فقط. حسابك ليس حساب موصّل.';

  @override
  String get loginSubtitle =>
      'سجّل الدخول بحساب الموصّل الخاص بك لمتابعة مهامك';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get logoutButton => 'تسجيل الخروج';

  @override
  String get mapTitle => 'الموقع على الخريطة';

  @override
  String get markAllRead => 'تحديد الكل كمقروء';

  @override
  String get nameLabel => 'الاسم';

  @override
  String get navAssignedTasks => 'المهام المسندة';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navNotifications => 'الإشعارات';

  @override
  String get navProfile => 'حسابي';

  @override
  String get navTasks => 'المهام';

  @override
  String get nextButton => 'التالي';

  @override
  String get noCoordinates => 'لا توجد إحداثيات متاحة لهذا العنوان';

  @override
  String get notesLabel => 'ملاحظات';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get orderStatus => 'حالة الطلب';

  @override
  String get parcelChemicals => 'مواد كيميائية';

  @override
  String get parcelDescription => 'الوصف';

  @override
  String get parcelDetailsTitle => 'تفاصيل الطرد';

  @override
  String get parcelFragile => 'قابل للكسر';

  @override
  String get parcelItemCount => 'عدد العناصر';

  @override
  String get parcelTypeBooks => 'كتب';

  @override
  String get parcelTypeClothes => 'ملابس';

  @override
  String get parcelTypeCosmetics => 'عناية وتجميل';

  @override
  String get parcelTypeDocuments => 'مستندات';

  @override
  String get parcelTypeElectronics => 'إلكترونيات';

  @override
  String get parcelTypeFood => 'أغذية';

  @override
  String get parcelTypeFurniture => 'أثاث';

  @override
  String get parcelTypeLabel => 'نوع الطرد';

  @override
  String get parcelTypeMedicine => 'أدوية';

  @override
  String get parcelTypeOther => 'أخرى';

  @override
  String get parcelTypeParcel => 'طرد عام';

  @override
  String get parcelTypeToys => 'ألعاب';

  @override
  String get parcelWeight => 'الوزن';

  @override
  String parcelsCount(int count) {
    return '$count طرود';
  }

  @override
  String get parcelsCountLabel => 'عدد الطرود';

  @override
  String get parcelsDetails => 'تفاصيل الطرود';

  @override
  String get parcelsSection => 'الطرود';

  @override
  String get passwordHint => 'أدخل كلمة المرور';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get passwordRequired => 'أدخل كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get phoneCopied => 'تم نسخ رقم الهاتف';

  @override
  String get phoneHint => '7XX XXX XXX';

  @override
  String get phoneInvalid => 'أدخل رقم هاتف يمني صحيح يبدأ بـ 7';

  @override
  String get phoneLabel => 'رقم الهاتف';

  @override
  String get phoneRequired => 'أدخل رقم الهاتف';

  @override
  String get pickupAddressTitle => 'عنوان الاستلام';

  @override
  String get pickupAppointment => 'موعد الاستلام';

  @override
  String get pickupCodeHint =>
      'أدخل رمز التحقق الذي يعطيه لك المرسل عند استلام الشحنة منه';

  @override
  String get pickupCodeTitle => 'تأكيد الاستلام';

  @override
  String get pickupPersonLabel => 'الشخص عند الاستلام';

  @override
  String get pickupTab => 'استلام من المرسل';

  @override
  String get priceNoteCustomer => 'سيظهر هذا السعر للعميل على التطبيق';

  @override
  String get pricingDetails => 'تفاصيل التسعير';

  @override
  String get profileTitle => 'حسابي';

  @override
  String receivedParcelsFromSender(int count) {
    return 'تم استلام $count طرود من المرسل';
  }

  @override
  String get receivedStatusDone => 'تم الاستلام من العميل';

  @override
  String get receivedSuccess => 'تم استلام الشحنة بنجاح';

  @override
  String get receivedTitle => 'استلام الشحنة';

  @override
  String get receiverBranchLabel => 'فرع التسليم';

  @override
  String get recipientLabel => 'المستلم';

  @override
  String get recipientSection => 'بيانات المستلم';

  @override
  String rialValue(String value) {
    return '$value ريال';
  }

  @override
  String get roleCourier => 'موصّل';

  @override
  String get routeLabel => 'المسار';

  @override
  String get sameCodeNote =>
      'هذا هو نفس رمز الاستلام الذي أعطاك إياه المرسل — أعطه لموظف الفرع عند تسليم الشحنة';

  @override
  String get senderBranchLabel => 'فرع الاستلام';

  @override
  String get shipmentNumber => 'رقم الشحنة';

  @override
  String get shippingChargeLabel => 'سعر الشحن (المسار + الوزن)';

  @override
  String get showOnMap => 'عرض على الخريطة';

  @override
  String get showOnMapButton => 'عرض على الخريطة';

  @override
  String get slotAfternoon => 'ظهراً';

  @override
  String get slotEvening => 'مساءً';

  @override
  String get slotMorning => 'صباحاً';

  @override
  String get startDeliveryMission => 'بدء مهمة التوصيل';

  @override
  String get startPickupMission => 'بدء مهمة الاستلام';

  @override
  String get statusAwaitingPickup => 'بانتظار مندوب استلام الشحنة';

  @override
  String get statusDelivered => 'تم التسليم';

  @override
  String get statusAtDestinationBranch => 'في فرع التسليم';

  @override
  String get statusAtSourceBranch => 'في فرع الاستلام';

  @override
  String get statusCancelled => 'ملغاة';

  @override
  String get statusInTransit => 'في الطريق إلى فرع التسليم';

  @override
  String get statusOnHold => 'معلقة';

  @override
  String get statusToSourceBranch => 'في طريقها إلى فرع الاستلام';

  @override
  String get statusLabel => 'الحالة';

  @override
  String get statusOutForDelivery => 'في طريقها إلى المستلم';

  @override
  String get systemPriceTitle => 'سعر النظام';

  @override
  String get tasksTitle => 'مهامي';

  @override
  String get themeLabel => 'المظهر';

  @override
  String get totalLabel => 'الإجمالي';

  @override
  String get totalParcels => 'اجمالي الطرود';

  @override
  String get totalWeight => 'الوزن الاجمالي';

  @override
  String get verifiedButton => 'تم التحقق';

  @override
  String verifiedCountOf(int done, int total) {
    return 'تم التحقق من $done من $total';
  }

  @override
  String get verifyAllDeclaredHint => 'يرجى التحقق من جميع الطرود المعلنة';

  @override
  String get verifyAllParcelsHint => 'يجب التحقق من تواجد جميع الطرود';

  @override
  String get verifyParcelsTitle => 'التحقق من الطرود';

  @override
  String get viewOnMapButton => 'عرض الموقع على الخريطة';

  @override
  String get weighEachHint => 'قم بوزن كل طرد وادخال الوزن الفعلي';

  @override
  String get weightsDoneButton => 'تم ادخال الاوزان';

  @override
  String get weightsTitle => 'اوزان الطرود';

  @override
  String get whatsappButton => 'واتساب';

  @override
  String get forgotPasswordLink => 'نسيت كلمة المرور؟';

  @override
  String get forgotPasswordTitle => 'استعادة كلمة المرور';

  @override
  String get forgotPasswordHint =>
      'أدخل رقم هاتفك وسنرسل لك رمز تحقق عبر رسالة نصية لتعيين كلمة مرور جديدة.';

  @override
  String get sendCodeButton => 'إرسال رمز التحقق';

  @override
  String get resetCodeSent =>
      'تم إرسال رمز التحقق إلى رقم هاتفك. أدخله مع كلمة المرور الجديدة.';

  @override
  String get changePhoneNumber => 'تغيير الرقم';

  @override
  String get smsCodeLabel => 'رمز التحقق';

  @override
  String get smsCodeRequired => 'أدخل رمز التحقق المرسل إليك';

  @override
  String get smsCodeInvalid =>
      'رمز التحقق غير صحيح، تأكد من الأرقام وحاول مجدداً';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get newPasswordRequired => 'أدخل كلمة المرور الجديدة';

  @override
  String get newPasswordTooShort =>
      'كلمة المرور الجديدة يجب أن تكون 8 أحرف على الأقل';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور الجديدة';

  @override
  String get confirmPasswordRequired => 'أكّد كلمة المرور الجديدة';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get resetPasswordButton => 'تعيين كلمة المرور الجديدة';

  @override
  String get passwordResetSuccess =>
      'تم تغيير كلمة المرور بنجاح. سجّل الدخول الآن بكلمة المرور الجديدة.';

  @override
  String get resendCodeButton => 'إعادة إرسال الرمز';

  @override
  String get changePasswordTitle => 'تغيير كلمة المرور';

  @override
  String get changePasswordHint =>
      'بياناتك الشخصية تديرها الإدارة ولا يمكن تعديلها من التطبيق، لكن يمكنك تغيير كلمة المرور الخاصة بك.';

  @override
  String get currentPasswordLabel => 'كلمة المرور الحالية';

  @override
  String get currentPasswordRequired => 'أدخل كلمة المرور الحالية';

  @override
  String get passwordSameAsCurrent =>
      'كلمة المرور الجديدة يجب أن تختلف عن الحالية';

  @override
  String get changePasswordButton => 'حفظ كلمة المرور الجديدة';

  @override
  String get passwordChangedSuccess => 'تم تغيير كلمة المرور بنجاح.';

  @override
  String get okButton => 'حسناً';

  @override
  String get notWeighedYet => 'لم يوزن بعد';

  @override
  String get priceNotCalculatedYet => 'لم يحسب بعد';

  @override
  String get notArrivedSenderBranchYet => 'لم تُسلَّم بعد';

  @override
  String get receiverBranchUnknown => 'غير محدد بعد';
}
