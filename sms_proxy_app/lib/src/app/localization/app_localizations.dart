import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/platform/sms_platform_contract.dart';

/// Bilingual (Arabic RTL / English LTR) localization strings for the app foundation.
final class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  static AppLocalizations of(BuildContext context) {
    final instance = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    assert(instance != null, 'AppLocalizations not found in widget tree.');
    return instance!;
  }

  bool get isArabic => locale.languageCode == 'ar';

  String _t({required String ar, required String en}) => isArabic ? ar : en;

  String get appTitle => _t(ar: 'وسيط الرسائل SMS Proxy', en: 'SMS Proxy');
  String get dashboardTitle =>
      _t(ar: 'لوحة الأساس المعماري', en: 'Foundation Overview');
  String get settingsTitle => _t(ar: 'الإعدادات', en: 'Settings');
  String get stageBadgeLabel => _t(
    ar: 'المرحلة 5 — ربط الطابور الحي جاهز',
    en: 'Stage 5 — Live Queue Ready',
  );
  String get noticeTitle =>
      _t(ar: 'تنبيه حالة التكامل', en: 'Integration Status Notice');
  String get noticeBody => _t(
    ar: 'تم ربط Firebase والتحقق الحي منه بنجاح (المرحلة 4 معتمدة). إرسال SMS الحقيقي يبقى موقوفاً حتى تحديد رقم اختبار وموافقتك.',
    en: 'Firebase is connected and live-verified (Stage 4 approved). Real SMS sending remains paused until you provide an approved test number.',
  );
  String get modulesSectionTitle => _t(
    ar: 'الوحدات المعمارية المعتمدة',
    en: 'Registered Architecture Modules',
  );
  String get environmentLabel => _t(ar: 'البيئة', en: 'Environment');
  String get appIdLabel => _t(ar: 'معرف التطبيق', en: 'Application ID');
  String get languageLabel => _t(ar: 'اللغة', en: 'Language');
  String get languageDescription => _t(
    ar: 'التبديل الفوري بين العربية (RTL) والإنجليزية (LTR).',
    en: 'Switch live between Arabic (RTL) and English (LTR).',
  );
  String get arabicLabel => 'العربية';
  String get englishLabel => 'English';
  String get themeLabel => _t(ar: 'المظهر', en: 'Theme');
  String get themeSystem => _t(ar: 'النظام', en: 'System');
  String get themeLight => _t(ar: 'فاتح', en: 'Light');
  String get themeDark => _t(ar: 'داكن', en: 'Dark');
  String get loadingLabel => _t(ar: 'جاري التحميل...', en: 'Loading...');
  String get emptyTitle =>
      _t(ar: 'لا توجد بيانات حالياً', en: 'No data available');
  String get errorTitle => _t(ar: 'حدث خطأ', en: 'Something went wrong');
  String get retryLabel => _t(ar: 'إعادة المحاولة', en: 'Retry');
  String get notFoundTitle => _t(ar: 'الصفحة غير موجودة', en: 'Page Not Found');
  String get goHomeLabel => _t(ar: 'العودة للرئيسية', en: 'Go Home');
  String get statusPlanned => _t(ar: 'مخطط', en: 'Planned');
  String get statusFoundation => _t(ar: 'أساس جاهز', en: 'Foundation');
  String get directionLabel => _t(ar: 'اتجاه الواجهة', en: 'Text Direction');
  String get directionRtl => 'RTL';
  String get directionLtr => 'LTR';
  String get openSettingsTooltip =>
      _t(ar: 'فتح الإعدادات', en: 'Open settings');

  String moduleName(String id) {
    return switch (id) {
      'authentication' => _t(ar: 'المصادقة', en: 'Authentication'),
      'device_activation' => _t(ar: 'تفعيل الأجهزة', en: 'Device Activation'),
      'device_approval' => _t(ar: 'اعتماد الأجهزة', en: 'Device Approval'),
      'gateway_management' => _t(ar: 'إدارة البوابة', en: 'Gateway Management'),
      'sms_queue' => _t(ar: 'طابور الرسائل', en: 'SMS Queue'),
      'sms_delivery' => _t(ar: 'إرسال الرسائل', en: 'SMS Delivery'),
      'licensing' => _t(ar: 'التراخيص', en: 'Licensing'),
      'administrator' => _t(ar: 'إدارة المسؤول', en: 'Administrator'),
      'audit_logs' => _t(ar: 'سجلات التدقيق', en: 'Audit Logs'),
      'dashboard' => _t(ar: 'لوحة التحكم', en: 'Dashboard'),
      _ => id,
    };
  }

  String plannedStageLabel(int stage) =>
      _t(ar: 'المرحلة $stage', en: 'Stage $stage');

  // Stage 5 local SMS diagnostics strings
  String get smsDiagnosticsTitle =>
      _t(ar: 'تشخيص بوابة SMS', en: 'SMS Gateway Diagnostics');
  String get openSmsDiagnosticsLabel =>
      _t(ar: 'فتح تشخيص بوابة SMS (محلي)', en: 'Open SMS Diagnostics (Local)');
  String get refreshLabel => _t(ar: 'تحديث', en: 'Refresh');
  String get realSmsBlockedNotice => _t(
    ar: 'اتصال Firebase وطابور RTDB (runTransaction) جاهزان بعد اعتماد المرحلة 4. إرسال SMS التلقائي عبر الشريحة موقوف حتى تحدد رقم الاختبار وتؤكد الإرسال.',
    en: 'Firebase and RTDB queue (runTransaction) are wired after Stage 4 approval. Automatic SIM SMS sending stays paused until you designate a test number and confirm.',
  );
  String get permissionsSectionTitle => _t(ar: 'الصلاحيات', en: 'Permissions');
  String get sendSmsPermissionLabel =>
      _t(ar: 'إذن إرسال SMS', en: 'SEND_SMS Permission');
  String get notificationsPermissionLabel =>
      _t(ar: 'إذن الإشعارات', en: 'Notifications Permission');
  String get requestPermissionsLabel =>
      _t(ar: 'طلب الصلاحيات', en: 'Request Permissions');
  String get grantedLabel => _t(ar: 'ممنوح', en: 'Granted');
  String get deniedLabel => _t(ar: 'غير ممنوح', en: 'Denied');
  String get deviceStatusTitle =>
      _t(ar: 'حالة الشريحة والاتصال', en: 'SIM & Connectivity');
  String get simStateLabel => _t(ar: 'حالة شريحة SIM', en: 'SIM Card State');
  String get networkStateLabel => _t(ar: 'حالة الإنترنت', en: 'Internet');
  String get onlineLabel => _t(ar: 'متصل', en: 'Online');
  String get offlineLabel => _t(ar: 'غير متصل', en: 'Offline');
  String get gatewayServiceTitle =>
      _t(ar: 'الخدمة الخلفية (Foreground)', en: 'Foreground Service');
  String get foregroundServiceTypeLabel =>
      _t(ar: 'نوع الخدمة', en: 'Service Type');
  String get serviceStatusLabel => _t(ar: 'حالة الخدمة', en: 'Service Status');
  String get runningLabel => _t(ar: 'تعمل', en: 'Running');
  String get stoppedLabel => _t(ar: 'متوقفة', en: 'Stopped');
  String get startServiceLabel => _t(ar: 'تشغيل الخدمة', en: 'Start Service');
  String get stopServiceLabel => _t(ar: 'إيقاف الخدمة', en: 'Stop Service');
  String get dispatchLedgerTitle => _t(
    ar: 'سجل منع الإرسال المكرر المحلي',
    en: 'Local Anti-Duplicate Ledger',
  );
  String get sentSemanticsNote => _t(
    ar: 'حالة sent تعني قبول الإرسال عبر sentIntent فقط وليست دليلاً على وصول الرسالة للمستلم.',
    en: 'Status "sent" only reflects sentIntent acceptance by the radio, not proof of delivery to the recipient.',
  );
  String get ledgerEntriesCountLabel =>
      _t(ar: 'إجمالي السجلات المحلية', en: 'Total Local Entries');
  String get ambiguousEntriesLabel =>
      _t(ar: 'حالات غامضة (لا إعادة تلقائية)', en: 'Ambiguous (No Auto-Retry)');
  String get reconcileLabel =>
      _t(ar: 'معالجة الطلبات المتقطعة', en: 'Reconcile Interrupted Dispatches');

  String simStateName(SimCardState state) => switch (state) {
    SimCardState.ready => _t(ar: 'جاهزة', en: 'Ready'),
    SimCardState.absent => _t(ar: 'لا توجد شريحة', en: 'No SIM'),
    SimCardState.locked => _t(ar: 'مقفلة', en: 'Locked'),
    SimCardState.notReady => _t(ar: 'غير جاهزة', en: 'Not Ready'),
    SimCardState.unknown => _t(ar: 'غير معروف', en: 'Unknown'),
  };

  // Debug-only live Firebase verification strings
  String get firebaseDiagTitle =>
      _t(ar: 'اختبار الاتصال الحي بـ Firebase', en: 'Firebase Live Check');
  String get debugOnlyBadge => _t(ar: 'Debug فقط', en: 'Debug Only');
  String get firebaseDiagSubtitle => _t(
    ar: 'قراءة فقط — لا يكتب أي بيانات في القاعدة، ولا يحفظ كلمة المرور، ولا يرسل SMS.',
    en: 'Read-only — never writes to RTDB, never saves your password, and never sends SMS.',
  );
  String get adminEmailLabel => _t(ar: 'بريد المشرف', en: 'Admin Email');
  String get adminPasswordLabel => _t(ar: 'كلمة المرور', en: 'Password');
  String get signInAndCheckAdminLabel =>
      _t(ar: 'دخول وفحص صلاحية المشرف', en: 'Sign In & Check Admin');
  String get adminCheckSuccessLabel =>
      _t(ar: 'نجاح (مشرف نشط)', en: 'Success (Active Admin)');
  String get adminCheckFailedLabel =>
      _t(ar: 'فشل / غير مصرح', en: 'Failed / Not Admin');
  String get recheckAdminLabel => _t(ar: 'إعادة الفحص', en: 'Recheck');
  String get signOutLabel => _t(ar: 'تسجيل خروج', en: 'Sign Out');

  // Stage 5 live auth & gateway console strings
  String get openGatewayConsoleLabel =>
      _t(ar: 'لوحة البوابة والطابور', en: 'Gateway & Queue Console');
  String get signInTitle => _t(ar: 'تسجيل الدخول', en: 'Sign In');
  String get signInSubtitle => _t(
    ar: 'سجّل الدخول بحساب مشغّل البوابة أو المشرف. تُفرض الصلاحيات في قواعد Firebase فقط.',
    en: 'Sign in with an operator or admin account. Permissions are enforced solely by Firebase rules.',
  );
  String get signInButtonLabel => _t(ar: 'دخول', en: 'Sign In');
  String get signInRequiredTitle =>
      _t(ar: 'يجب تسجيل الدخول للوصول للبوابة', en: 'Sign in required');
  String get gatewayConsoleTitle =>
      _t(ar: 'لوحة البوابة والطابور', en: 'Gateway Console');
  String get roleAdminLabel => _t(ar: 'مشرف', en: 'Admin');
  String get roleOperatorLabel => _t(ar: 'مشغّل بوابة', en: 'Operator');
  String get liveAutoSendDisabledNotice => _t(
    ar: 'مراقبة الطابور حية (runTransaction جاهزة). الإرسال التلقائي الحقيقي عبر SIM موقوف حتى تحدد رقم اختبار وتوافق.',
    en: 'Live queue monitoring is active (runTransaction ready). Real SIM auto-dispatch remains OFF until you designate a test number.',
  );
  String get noGatewaysRegisteredTitle =>
      _t(ar: 'لا توجد بوابات مسجّلة لهذا الحساب', en: 'No gateways registered');
  String get registerGatewayTitle =>
      _t(ar: 'تسجيل بوابة جديدة (مشرف فقط)', en: 'Register Gateway (Admin)');
  String get gatewayIdLabel => _t(ar: 'معرّف البوابة', en: 'Gateway ID');
  String get gatewayNameLabel => _t(ar: 'اسم البوابة', en: 'Gateway Name');
  String get gatewayPhoneLabel =>
      _t(ar: 'رقم هاتف البوابة (E.164)', en: 'Gateway Phone (E.164)');
  String get registerGatewayButtonLabel =>
      _t(ar: 'تسجيل البوابة', en: 'Register Gateway');

  // Stage 6 licensing, device activation & hidden admin mode strings
  String get openDeviceActivationLabel =>
      _t(ar: 'تفعيل الجهاز', en: 'Device Activation');
  String get deviceActivationTitle =>
      _t(ar: 'تفعيل الجهاز (بدون SMS)', en: 'Device Activation (No SMS)');
  String get activationIntroBody => _t(
    ar: 'يرسل هذا النموذج طلباً بحالة pending إلى Firebase. لا يمكن للجهاز اعتماد نفسه أو إصدار ترخيص.',
    en: 'This form submits a pending request to Firebase. A device cannot self-approve or issue a license.',
  );
  String get deviceIdLabel => _t(ar: 'معرّف الجهاز', en: 'Device ID');
  String get productIdLabel => _t(ar: 'معرّف المنتج', en: 'Product ID');
  String get deviceLabelField =>
      _t(ar: 'اسم الجهاز (اختياري)', en: 'Device Label (Optional)');
  String get contactPhoneLabel => _t(
    ar: 'رقم التواصل E.164 (اختياري)',
    en: 'Contact Phone E.164 (Optional)',
  );
  String get adminWhatsappPhoneLabel => _t(
    ar: 'رقم واتساب المشرف E.164 (اختياري)',
    en: 'Admin WhatsApp Phone E.164 (Optional)',
  );
  String get submitActivationRequestLabel =>
      _t(ar: 'إرسال طلب التفعيل', en: 'Submit Activation Request');
  String get whatsappHandoffTitle =>
      _t(ar: 'رابط تسليم عبر واتساب', en: 'WhatsApp Handoff Link');
  String get whatsappHonestyNotice => _t(
    ar: 'إنشاء رابط واتساب أو نسخه لا يثبت إرسال الرسالة أو استلامها أو اعتماد الجهاز. الاعتماد يتم فقط من حساب مشرف مصرح به عبر Firebase.',
    en: 'Generating or copying a WhatsApp link does not prove sending, delivery, or approval. Approval happens only via an authenticated Admin in Firebase.',
  );
  String get copyLinkLabel => _t(ar: 'نسخ الرابط', en: 'Copy Link');
  String get linkCopiedMessage =>
      _t(ar: 'تم نسخ الرابط إلى الحافظة.', en: 'Link copied to clipboard.');
  String get myRequestsTitle =>
      _t(ar: 'طلبات التفعيل الخاصة بي', en: 'My Activation Requests');
  String get noRequestsTitle =>
      _t(ar: 'لا توجد طلبات تفعيل حالياً', en: 'No activation requests yet');
  String get adminModeTitle => _t(ar: 'وضع المشرف', en: 'Admin Mode');
  String get adminHiddenHint => _t(
    ar: 'ملاحظة أمنية: إخفاء الدخول إلى وضع المشرف هو تنظيم للواجهة فقط، وتُفرض الصلاحية الحقيقية بقواعد Firebase RTDB.',
    en: 'Security note: hiding Admin Mode entry is UX only. Authorization is enforced strictly by Firebase RTDB security rules.',
  );
  String get accessDeniedTitle =>
      _t(ar: 'غير مصرح بالوصول', en: 'Access Denied');
  String get accessDeniedBody => _t(
    ar: 'هذا الحساب ليس مشرفاً نشطاً. تمنع قواعد Firebase قراءة أو تعديل طلبات الاعتماد والتراخيص لغير المشرفين.',
    en: 'This account is not an active administrator. Firebase rules strictly block non-admins from reading or modifying approvals and licenses.',
  );
  String get tabRequestsLabel => _t(ar: 'الطلبات', en: 'Requests');
  String get tabDevicesLabel => _t(ar: 'الأجهزة', en: 'Devices');
  String get tabLicensesLabel => _t(ar: 'التراخيص', en: 'Licenses');
  String get approveTrial30Label =>
      _t(ar: 'اعتماد (تجريبي 30 يوماً)', en: 'Approve (30d Trial)');
  String get rejectLabel => _t(ar: 'رفض', en: 'Reject');
  String get rejectionReasonLabel =>
      _t(ar: 'سبب الرفض', en: 'Rejection Reason');
  String get cancelLabel => _t(ar: 'إلغاء', en: 'Cancel');
  String get revokeDeviceLabel => _t(ar: 'سحب الاعتماد', en: 'Revoke Device');
  String get noDevicesTitle =>
      _t(ar: 'لا توجد أجهزة مسجّلة', en: 'No devices registered');
  String get noLicensesTitle =>
      _t(ar: 'لا توجد تراخيص مسجّلة', en: 'No licenses issued');
  String get activateLabel => _t(ar: 'تفعيل', en: 'Activate');
  String get suspendLabel => _t(ar: 'إيقاف مؤقت', en: 'Suspend');
  String get revokeLabel => _t(ar: 'إلغاء نهائي', en: 'Revoke');
  String get licenseRevisionLabel => _t(ar: 'الإصدار', en: 'Revision');
  String get licenseExpiresLabel => _t(ar: 'ينتهي في', en: 'Expires At');
  String get serverClockNote => _t(
    ar: 'التحقق الأمني من انتهاء الترخيص يعتمد على وقت خادم Firebase (now) وليس ساعة الجهاز وحدها.',
    en: 'Security-critical expiry enforcement relies on Firebase server time (now), not the device clock alone.',
  );
  String get pendingStatusLabel => _t(ar: 'قيد الانتظار', en: 'Pending');
  String get approvedStatusLabel => _t(ar: 'معتمد', en: 'Approved');
  String get rejectedStatusLabel => _t(ar: 'مرفوض', en: 'Rejected');
  String get revokedStatusLabel => _t(ar: 'مسحوب', en: 'Revoked');
  String licenseStatusLabel(String status) => switch (status) {
    'trial' => _t(ar: 'تجريبي (30 يوماً)', en: 'Trial (30d)'),
    'active' => _t(ar: 'نشط', en: 'Active'),
    'expired' => _t(ar: 'منتهي', en: 'Expired'),
    'suspended' => _t(ar: 'موقوف', en: 'Suspended'),
    'revoked' => _t(ar: 'ملغى', en: 'Revoked'),
    _ => status,
  };
  String get actionSuccessLabel =>
      _t(ar: 'تمت العملية بنجاح.', en: 'Action completed.');

  // Debug-only single SMS test strings (approved real-device test only)
  String get debugSingleSmsTitle =>
      _t(ar: 'اختبار إرسال SMS واحدة (يدوي)', en: 'Single SMS Test (Manual)');
  String get debugSingleSmsSubtitle => _t(
    ar: 'رسالة واحدة فقط بتأكيد صريح عبر SmsManager وsentIntent. لا يُحفظ رقم الهاتف في المستودع ولا يُعاد الإرسال تلقائياً.',
    en: 'One SMS only with explicit confirmation via SmsManager and sentIntent. Phone number is never committed and never auto-retried.',
  );
  String get testDestinationPhoneLabel =>
      _t(ar: 'رقم الاختبار (E.164)', en: 'Test Destination Phone (E.164)');
  String get testMessageBodyLabel =>
      _t(ar: 'نص رسالة الاختبار', en: 'Test Message Body');
  String get defaultTestMessageBody => _t(
    ar: 'تجربة بوابة SMS Proxy - رسالة اختبار واحدة',
    en: 'SMS Proxy gateway test - single message',
  );
  String get sendOneTestSmsLabel =>
      _t(ar: 'إرسال رسالة اختبار واحدة', en: 'Send 1 Test SMS');
  String get confirmRealSmsTitle =>
      _t(ar: 'تأكيد إرسال SMS حقيقية', en: 'Confirm Real SMS Send');
  String get confirmRealSmsWarning => _t(
    ar: 'سيتم إرسال رسالة نصية حقيقية واحدة من شريحة SIM وقد تُحتسب من رصيدك. هل تؤكد الإرسال؟',
    en: 'This will send 1 real SMS via your SIM card and may incur carrier charges. Confirm?',
  );
  String get confirmSendLabel => _t(ar: 'نعم، أرسل الآن', en: 'Yes, Send Now');
  String get smsHandoffAcceptedLabel => _t(
    ar: 'تم تسليمها للراديو — بانتظار نتيجة sentIntent...',
    en: 'Handed to radio — waiting for sentIntent result...',
  );
  String get smsNeedsPermissionAndSimNotice => _t(
    ar: 'يجب منح إذن SEND_SMS وتوفر شريحة SIM جاهزة قبل الاختبار.',
    en: 'SEND_SMS permission and a ready SIM card are required before testing.',
  );
  String get sentIntentOkLabel => _t(
    ar: 'sent_ok (قُبلت بالراديو — ليست إثبات وصول)',
    en: 'sent_ok (accepted by radio — not delivery proof)',
  );
  String get sentIntentFailedLabel =>
      _t(ar: 'فشل مؤكد عبر sentIntent', en: 'Confirmed sentIntent failure');
  String get sentIntentAmbiguousLabel =>
      _t(ar: 'حالة غامضة (لا إعادة تلقائية)', en: 'Ambiguous (no auto-retry)');
}

final class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return locale.languageCode == 'ar' || locale.languageCode == 'en';
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
