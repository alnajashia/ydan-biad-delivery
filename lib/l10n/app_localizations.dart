import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @activeStatus.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get activeStatus;

  /// No description provided for @addressSection.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get addressSection;

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'يد بيد للموصلين'**
  String get appTitle;

  /// No description provided for @assignedTasksTitle.
  ///
  /// In ar, this message translates to:
  /// **'المهام المسندة'**
  String get assignedTasksTitle;

  /// No description provided for @branchHandoverCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز تأكيد التسليم للفرع'**
  String get branchHandoverCode;

  /// No description provided for @branchHandoverHint.
  ///
  /// In ar, this message translates to:
  /// **'اعط هذا الرمز لموظف الفرع عند تسليم الشحنة للفرع للتأكيد انك قمت بتسليم الشحنة'**
  String get branchHandoverHint;

  /// No description provided for @callButton.
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get callButton;

  /// No description provided for @cannotOpenLink.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الرابط — تم نسخه بدلاً من ذلك'**
  String get cannotOpenLink;

  /// No description provided for @phoneNotAvailable.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف غير متوفر بعد'**
  String get phoneNotAvailable;

  /// No description provided for @senderPhoneMissing.
  ///
  /// In ar, this message translates to:
  /// **'رقم هاتف المرسل غير متوفر في بيانات هذه المهمة — تواصل مع الفرع للحصول عليه'**
  String get senderPhoneMissing;

  /// No description provided for @recipientPhoneMissing.
  ///
  /// In ar, this message translates to:
  /// **'رقم هاتف المستلم غير متوفر في بيانات هذه المهمة — تواصل مع الفرع للحصول عليه'**
  String get recipientPhoneMissing;

  /// No description provided for @phoneNumberInvalid.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف غير صحيح، لا يمكن التواصل به — تحقق من الرقم أو تواصل مع الفرع'**
  String get phoneNumberInvalid;

  /// No description provided for @checkLocationHint.
  ///
  /// In ar, this message translates to:
  /// **'يرجى التأكد من انك في الموقع الصحيح للمتابعة'**
  String get checkLocationHint;

  /// No description provided for @codeHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الرمز'**
  String get codeHint;

  /// No description provided for @codeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get codeLabel;

  /// No description provided for @codeRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق'**
  String get codeRequired;

  /// No description provided for @confirmButton.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirmButton;

  /// No description provided for @confirmDeliveryAction.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التسليم'**
  String get confirmDeliveryAction;

  /// No description provided for @copiedToClipboard.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ الرمز'**
  String get copiedToClipboard;

  /// No description provided for @customerSection.
  ///
  /// In ar, this message translates to:
  /// **'بيانات العميل'**
  String get customerSection;

  /// No description provided for @deliverShipmentButton.
  ///
  /// In ar, this message translates to:
  /// **'تسليم الشحنة'**
  String get deliverShipmentButton;

  /// No description provided for @deliveredParcelsToRecipient.
  ///
  /// In ar, this message translates to:
  /// **'تم تسليم {count} طرود للمستلم'**
  String deliveredParcelsToRecipient(int count);

  /// No description provided for @deliveredSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تسليم الشحنة للمستلم بنجاح'**
  String get deliveredSuccess;

  /// No description provided for @deliveredTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسليم الشحنة'**
  String get deliveredTitle;

  /// No description provided for @deliveryAddressTitle.
  ///
  /// In ar, this message translates to:
  /// **'عنوان التسليم'**
  String get deliveryAddressTitle;

  /// No description provided for @deliveryAppointment.
  ///
  /// In ar, this message translates to:
  /// **'موعد التسليم'**
  String get deliveryAppointment;

  /// No description provided for @deliveryCodeHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق الذي يعطيه لك المستلم عند تسليم الشحنة إليه'**
  String get deliveryCodeHint;

  /// No description provided for @deliveryCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التسليم'**
  String get deliveryCodeTitle;

  /// No description provided for @deliveryFeeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رسوم التوصيل للمنزل'**
  String get deliveryFeeLabel;

  /// No description provided for @deliveryTab.
  ///
  /// In ar, this message translates to:
  /// **'توصيل للمستلم'**
  String get deliveryTab;

  /// No description provided for @detailsDeliveryTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل طلب التسليم'**
  String get detailsDeliveryTitle;

  /// No description provided for @detailsPickupTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل طلب الاستلام'**
  String get detailsPickupTitle;

  /// No description provided for @emptyAssignedTasks.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام مسندة إليك'**
  String get emptyAssignedTasks;

  /// No description provided for @emptyDeliveryTasks.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام توصيل مسندة إليك حالياً'**
  String get emptyDeliveryTasks;

  /// No description provided for @emptyNotifications.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات حالياً'**
  String get emptyNotifications;

  /// No description provided for @emptyPickupTasks.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام استلام مسندة إليك حالياً'**
  String get emptyPickupTasks;

  /// No description provided for @favoritesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام مفضلة بعد'**
  String get favoritesEmpty;

  /// No description provided for @favoritesTitle.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get favoritesTitle;

  /// No description provided for @filterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get filterAll;

  /// No description provided for @filterCurrent.
  ///
  /// In ar, this message translates to:
  /// **'المهام الحالية'**
  String get filterCurrent;

  /// No description provided for @filterDone.
  ///
  /// In ar, this message translates to:
  /// **'منجزة'**
  String get filterDone;

  /// No description provided for @filterInProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد الإنجاز'**
  String get filterInProgress;

  /// No description provided for @filterNotDone.
  ///
  /// In ar, this message translates to:
  /// **'غير منجزة'**
  String get filterNotDone;

  /// No description provided for @finalPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر النهائي'**
  String get finalPrice;

  /// No description provided for @finishButton.
  ///
  /// In ar, this message translates to:
  /// **'انهاء'**
  String get finishButton;

  /// No description provided for @genericError.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ غير متوقع. حاول مرة أخرى.'**
  String get genericError;

  /// No description provided for @homeCurrentTask.
  ///
  /// In ar, this message translates to:
  /// **'المهمة الحالية'**
  String get homeCurrentTask;

  /// No description provided for @homeDoneTasks.
  ///
  /// In ar, this message translates to:
  /// **'المهام المنجزة'**
  String get homeDoneTasks;

  /// No description provided for @homeNoCurrentTask.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهمة تعمل عليها حالياً'**
  String get homeNoCurrentTask;

  /// No description provided for @homeRemainingTasks.
  ///
  /// In ar, this message translates to:
  /// **'المهام المتبقية'**
  String get homeRemainingTasks;

  /// No description provided for @homeTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get homeTitle;

  /// No description provided for @homeTotalTasks.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المهام'**
  String get homeTotalTasks;

  /// No description provided for @kgValue.
  ///
  /// In ar, this message translates to:
  /// **'{value} كجم'**
  String kgValue(String value);

  /// No description provided for @languageLabel.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get languageLabel;

  /// No description provided for @linkCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ الرابط'**
  String get linkCopied;

  /// No description provided for @locationTitle.
  ///
  /// In ar, this message translates to:
  /// **'الموقع'**
  String get locationTitle;

  /// No description provided for @loginButton.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get loginButton;

  /// No description provided for @loginErrorNotActive.
  ///
  /// In ar, this message translates to:
  /// **'حسابك غير مفعّل بعد. تواصل مع الإدارة لتفعيل الحساب.'**
  String get loginErrorNotActive;

  /// No description provided for @loginErrorNotCourier.
  ///
  /// In ar, this message translates to:
  /// **'هذا التطبيق مخصص للموصّلين فقط. حسابك ليس حساب موصّل.'**
  String get loginErrorNotCourier;

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول بحساب الموصّل الخاص بك لمتابعة مهامك'**
  String get loginSubtitle;

  /// No description provided for @loginTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get loginTitle;

  /// No description provided for @logoutButton.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get logoutButton;

  /// No description provided for @mapTitle.
  ///
  /// In ar, this message translates to:
  /// **'الموقع على الخريطة'**
  String get mapTitle;

  /// No description provided for @markAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get markAllRead;

  /// No description provided for @nameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get nameLabel;

  /// No description provided for @navAssignedTasks.
  ///
  /// In ar, this message translates to:
  /// **'المهام المسندة'**
  String get navAssignedTasks;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get navNotifications;

  /// No description provided for @navProfile.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get navProfile;

  /// No description provided for @navTasks.
  ///
  /// In ar, this message translates to:
  /// **'المهام'**
  String get navTasks;

  /// No description provided for @nextButton.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get nextButton;

  /// No description provided for @noCoordinates.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إحداثيات متاحة لهذا العنوان'**
  String get noCoordinates;

  /// No description provided for @notesLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get notesLabel;

  /// No description provided for @notificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notificationsTitle;

  /// No description provided for @orderStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة الطلب'**
  String get orderStatus;

  /// No description provided for @parcelChemicals.
  ///
  /// In ar, this message translates to:
  /// **'مواد كيميائية'**
  String get parcelChemicals;

  /// No description provided for @parcelDescription.
  ///
  /// In ar, this message translates to:
  /// **'الوصف'**
  String get parcelDescription;

  /// No description provided for @parcelDetailsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الطرد'**
  String get parcelDetailsTitle;

  /// No description provided for @parcelFragile.
  ///
  /// In ar, this message translates to:
  /// **'قابل للكسر'**
  String get parcelFragile;

  /// No description provided for @parcelItemCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد العناصر'**
  String get parcelItemCount;

  /// No description provided for @parcelTypeBooks.
  ///
  /// In ar, this message translates to:
  /// **'كتب'**
  String get parcelTypeBooks;

  /// No description provided for @parcelTypeClothes.
  ///
  /// In ar, this message translates to:
  /// **'ملابس'**
  String get parcelTypeClothes;

  /// No description provided for @parcelTypeCosmetics.
  ///
  /// In ar, this message translates to:
  /// **'عناية وتجميل'**
  String get parcelTypeCosmetics;

  /// No description provided for @parcelTypeDocuments.
  ///
  /// In ar, this message translates to:
  /// **'مستندات'**
  String get parcelTypeDocuments;

  /// No description provided for @parcelTypeElectronics.
  ///
  /// In ar, this message translates to:
  /// **'إلكترونيات'**
  String get parcelTypeElectronics;

  /// No description provided for @parcelTypeFood.
  ///
  /// In ar, this message translates to:
  /// **'أغذية'**
  String get parcelTypeFood;

  /// No description provided for @parcelTypeFurniture.
  ///
  /// In ar, this message translates to:
  /// **'أثاث'**
  String get parcelTypeFurniture;

  /// No description provided for @parcelTypeLabel.
  ///
  /// In ar, this message translates to:
  /// **'نوع الطرد'**
  String get parcelTypeLabel;

  /// No description provided for @parcelTypeMedicine.
  ///
  /// In ar, this message translates to:
  /// **'أدوية'**
  String get parcelTypeMedicine;

  /// No description provided for @parcelTypeOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get parcelTypeOther;

  /// No description provided for @parcelTypeParcel.
  ///
  /// In ar, this message translates to:
  /// **'طرد عام'**
  String get parcelTypeParcel;

  /// No description provided for @parcelTypeToys.
  ///
  /// In ar, this message translates to:
  /// **'ألعاب'**
  String get parcelTypeToys;

  /// No description provided for @parcelWeight.
  ///
  /// In ar, this message translates to:
  /// **'الوزن'**
  String get parcelWeight;

  /// No description provided for @parcelsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} طرود'**
  String parcelsCount(int count);

  /// No description provided for @parcelsCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'عدد الطرود'**
  String get parcelsCountLabel;

  /// No description provided for @parcelsDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الطرود'**
  String get parcelsDetails;

  /// No description provided for @parcelsSection.
  ///
  /// In ar, this message translates to:
  /// **'الطرود'**
  String get parcelsSection;

  /// No description provided for @passwordHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور'**
  String get passwordHint;

  /// No description provided for @passwordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get passwordLabel;

  /// No description provided for @passwordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور'**
  String get passwordRequired;

  /// No description provided for @showPassword.
  ///
  /// In ar, this message translates to:
  /// **'إظهار كلمة المرور'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء كلمة المرور'**
  String get hidePassword;

  /// No description provided for @phoneCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ رقم الهاتف'**
  String get phoneCopied;

  /// No description provided for @phoneHint.
  ///
  /// In ar, this message translates to:
  /// **'7XX XXX XXX'**
  String get phoneHint;

  /// No description provided for @phoneInvalid.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم هاتف يمني صحيح يبدأ بـ 7'**
  String get phoneInvalid;

  /// No description provided for @phoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get phoneLabel;

  /// No description provided for @phoneRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم الهاتف'**
  String get phoneRequired;

  /// No description provided for @pickupAddressTitle.
  ///
  /// In ar, this message translates to:
  /// **'عنوان الاستلام'**
  String get pickupAddressTitle;

  /// No description provided for @pickupAppointment.
  ///
  /// In ar, this message translates to:
  /// **'موعد الاستلام'**
  String get pickupAppointment;

  /// No description provided for @pickupCodeHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق الذي يعطيه لك المرسل عند استلام الشحنة منه'**
  String get pickupCodeHint;

  /// No description provided for @pickupCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الاستلام'**
  String get pickupCodeTitle;

  /// No description provided for @pickupPersonLabel.
  ///
  /// In ar, this message translates to:
  /// **'الشخص عند الاستلام'**
  String get pickupPersonLabel;

  /// No description provided for @pickupTab.
  ///
  /// In ar, this message translates to:
  /// **'استلام من المرسل'**
  String get pickupTab;

  /// No description provided for @priceNoteCustomer.
  ///
  /// In ar, this message translates to:
  /// **'سيظهر هذا السعر للعميل على التطبيق'**
  String get priceNoteCustomer;

  /// No description provided for @pricingDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل التسعير'**
  String get pricingDetails;

  /// No description provided for @profileTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get profileTitle;

  /// No description provided for @receivedParcelsFromSender.
  ///
  /// In ar, this message translates to:
  /// **'تم استلام {count} طرود من المرسل'**
  String receivedParcelsFromSender(int count);

  /// No description provided for @receivedStatusDone.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام من العميل'**
  String get receivedStatusDone;

  /// No description provided for @receivedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم استلام الشحنة بنجاح'**
  String get receivedSuccess;

  /// No description provided for @receivedTitle.
  ///
  /// In ar, this message translates to:
  /// **'استلام الشحنة'**
  String get receivedTitle;

  /// No description provided for @receiverBranchLabel.
  ///
  /// In ar, this message translates to:
  /// **'فرع التسليم'**
  String get receiverBranchLabel;

  /// No description provided for @recipientLabel.
  ///
  /// In ar, this message translates to:
  /// **'المستلم'**
  String get recipientLabel;

  /// No description provided for @recipientSection.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المستلم'**
  String get recipientSection;

  /// No description provided for @rialValue.
  ///
  /// In ar, this message translates to:
  /// **'{value} ريال'**
  String rialValue(String value);

  /// No description provided for @roleCourier.
  ///
  /// In ar, this message translates to:
  /// **'موصّل'**
  String get roleCourier;

  /// No description provided for @routeLabel.
  ///
  /// In ar, this message translates to:
  /// **'المسار'**
  String get routeLabel;

  /// No description provided for @sameCodeNote.
  ///
  /// In ar, this message translates to:
  /// **'هذا هو نفس رمز الاستلام الذي أعطاك إياه المرسل — أعطه لموظف الفرع عند تسليم الشحنة'**
  String get sameCodeNote;

  /// No description provided for @senderBranchLabel.
  ///
  /// In ar, this message translates to:
  /// **'فرع الاستلام'**
  String get senderBranchLabel;

  /// No description provided for @shipmentNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الشحنة'**
  String get shipmentNumber;

  /// No description provided for @shippingChargeLabel.
  ///
  /// In ar, this message translates to:
  /// **'سعر الشحن (المسار + الوزن)'**
  String get shippingChargeLabel;

  /// No description provided for @showOnMap.
  ///
  /// In ar, this message translates to:
  /// **'عرض على الخريطة'**
  String get showOnMap;

  /// No description provided for @showOnMapButton.
  ///
  /// In ar, this message translates to:
  /// **'عرض على الخريطة'**
  String get showOnMapButton;

  /// No description provided for @slotAfternoon.
  ///
  /// In ar, this message translates to:
  /// **'ظهراً'**
  String get slotAfternoon;

  /// No description provided for @slotEvening.
  ///
  /// In ar, this message translates to:
  /// **'مساءً'**
  String get slotEvening;

  /// No description provided for @slotMorning.
  ///
  /// In ar, this message translates to:
  /// **'صباحاً'**
  String get slotMorning;

  /// No description provided for @startDeliveryMission.
  ///
  /// In ar, this message translates to:
  /// **'بدء مهمة التوصيل'**
  String get startDeliveryMission;

  /// No description provided for @startPickupMission.
  ///
  /// In ar, this message translates to:
  /// **'بدء مهمة الاستلام'**
  String get startPickupMission;

  /// No description provided for @statusAwaitingPickup.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار مندوب استلام الشحنة'**
  String get statusAwaitingPickup;

  /// No description provided for @statusDelivered.
  ///
  /// In ar, this message translates to:
  /// **'تم التسليم'**
  String get statusDelivered;

  /// No description provided for @statusAtDestinationBranch.
  ///
  /// In ar, this message translates to:
  /// **'في فرع التسليم'**
  String get statusAtDestinationBranch;

  /// No description provided for @statusAtSourceBranch.
  ///
  /// In ar, this message translates to:
  /// **'في فرع الاستلام'**
  String get statusAtSourceBranch;

  /// No description provided for @statusCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغاة'**
  String get statusCancelled;

  /// No description provided for @statusInTransit.
  ///
  /// In ar, this message translates to:
  /// **'في الطريق إلى فرع التسليم'**
  String get statusInTransit;

  /// No description provided for @statusOnHold.
  ///
  /// In ar, this message translates to:
  /// **'معلقة'**
  String get statusOnHold;

  /// No description provided for @statusToSourceBranch.
  ///
  /// In ar, this message translates to:
  /// **'في طريقها إلى فرع الاستلام'**
  String get statusToSourceBranch;

  /// No description provided for @statusLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get statusLabel;

  /// No description provided for @statusOutForDelivery.
  ///
  /// In ar, this message translates to:
  /// **'في طريقها إلى المستلم'**
  String get statusOutForDelivery;

  /// No description provided for @systemPriceTitle.
  ///
  /// In ar, this message translates to:
  /// **'سعر النظام'**
  String get systemPriceTitle;

  /// No description provided for @tasksTitle.
  ///
  /// In ar, this message translates to:
  /// **'مهامي'**
  String get tasksTitle;

  /// No description provided for @themeLabel.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get themeLabel;

  /// No description provided for @totalLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get totalLabel;

  /// No description provided for @totalParcels.
  ///
  /// In ar, this message translates to:
  /// **'اجمالي الطرود'**
  String get totalParcels;

  /// No description provided for @totalWeight.
  ///
  /// In ar, this message translates to:
  /// **'الوزن الاجمالي'**
  String get totalWeight;

  /// No description provided for @verifiedButton.
  ///
  /// In ar, this message translates to:
  /// **'تم التحقق'**
  String get verifiedButton;

  /// No description provided for @verifiedCountOf.
  ///
  /// In ar, this message translates to:
  /// **'تم التحقق من {done} من {total}'**
  String verifiedCountOf(int done, int total);

  /// No description provided for @verifyAllDeclaredHint.
  ///
  /// In ar, this message translates to:
  /// **'يرجى التحقق من جميع الطرود المعلنة'**
  String get verifyAllDeclaredHint;

  /// No description provided for @verifyAllParcelsHint.
  ///
  /// In ar, this message translates to:
  /// **'يجب التحقق من تواجد جميع الطرود'**
  String get verifyAllParcelsHint;

  /// No description provided for @verifyParcelsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحقق من الطرود'**
  String get verifyParcelsTitle;

  /// No description provided for @viewOnMapButton.
  ///
  /// In ar, this message translates to:
  /// **'عرض الموقع على الخريطة'**
  String get viewOnMapButton;

  /// No description provided for @weighEachHint.
  ///
  /// In ar, this message translates to:
  /// **'قم بوزن كل طرد وادخال الوزن الفعلي'**
  String get weighEachHint;

  /// No description provided for @weightsDoneButton.
  ///
  /// In ar, this message translates to:
  /// **'تم ادخال الاوزان'**
  String get weightsDoneButton;

  /// No description provided for @weightsTitle.
  ///
  /// In ar, this message translates to:
  /// **'اوزان الطرود'**
  String get weightsTitle;

  /// No description provided for @whatsappButton.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsappButton;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور؟'**
  String get forgotPasswordLink;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'استعادة كلمة المرور'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم هاتفك وسنرسل لك رمز تحقق عبر رسالة نصية لتعيين كلمة مرور جديدة.'**
  String get forgotPasswordHint;

  /// No description provided for @sendCodeButton.
  ///
  /// In ar, this message translates to:
  /// **'إرسال رمز التحقق'**
  String get sendCodeButton;

  /// No description provided for @resetCodeSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال رمز التحقق إلى رقم هاتفك. أدخله مع كلمة المرور الجديدة.'**
  String get resetCodeSent;

  /// No description provided for @changePhoneNumber.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الرقم'**
  String get changePhoneNumber;

  /// No description provided for @smsCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get smsCodeLabel;

  /// No description provided for @smsCodeRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق المرسل إليك'**
  String get smsCodeRequired;

  /// No description provided for @smsCodeInvalid.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق غير صحيح، تأكد من الأرقام وحاول مجدداً'**
  String get smsCodeInvalid;

  /// No description provided for @newPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة'**
  String get newPasswordLabel;

  /// No description provided for @newPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور الجديدة'**
  String get newPasswordRequired;

  /// No description provided for @newPasswordTooShort.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة يجب أن تكون 8 أحرف على الأقل'**
  String get newPasswordTooShort;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور الجديدة'**
  String get confirmPasswordLabel;

  /// No description provided for @confirmPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أكّد كلمة المرور الجديدة'**
  String get confirmPasswordRequired;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين'**
  String get passwordsDoNotMatch;

  /// No description provided for @resetPasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'تعيين كلمة المرور الجديدة'**
  String get resetPasswordButton;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور بنجاح. سجّل الدخول الآن بكلمة المرور الجديدة.'**
  String get passwordResetSuccess;

  /// No description provided for @resendCodeButton.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الرمز'**
  String get resendCodeButton;

  /// No description provided for @changePasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordHint.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك الشخصية تديرها الإدارة ولا يمكن تعديلها من التطبيق، لكن يمكنك تغيير كلمة المرور الخاصة بك.'**
  String get changePasswordHint;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية'**
  String get currentPasswordLabel;

  /// No description provided for @currentPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور الحالية'**
  String get currentPasswordRequired;

  /// No description provided for @passwordSameAsCurrent.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة يجب أن تختلف عن الحالية'**
  String get passwordSameAsCurrent;

  /// No description provided for @changePasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'حفظ كلمة المرور الجديدة'**
  String get changePasswordButton;

  /// No description provided for @passwordChangedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور بنجاح.'**
  String get passwordChangedSuccess;

  /// No description provided for @okButton.
  ///
  /// In ar, this message translates to:
  /// **'حسناً'**
  String get okButton;

  /// No description provided for @notWeighedYet.
  ///
  /// In ar, this message translates to:
  /// **'لم يوزن بعد'**
  String get notWeighedYet;

  /// No description provided for @priceNotCalculatedYet.
  ///
  /// In ar, this message translates to:
  /// **'لم يحسب بعد'**
  String get priceNotCalculatedYet;

  /// No description provided for @notArrivedSenderBranchYet.
  ///
  /// In ar, this message translates to:
  /// **'لم تُسلَّم بعد'**
  String get notArrivedSenderBranchYet;

  /// No description provided for @receiverBranchUnknown.
  ///
  /// In ar, this message translates to:
  /// **'غير محدد بعد'**
  String get receiverBranchUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
