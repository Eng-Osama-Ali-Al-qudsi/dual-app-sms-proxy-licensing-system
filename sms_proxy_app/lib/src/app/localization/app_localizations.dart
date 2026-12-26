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
    ar: 'المرحلة 2 — الأسس المعمارية جاهزة',
    en: 'Stage 2 — Architecture Foundations Ready',
  );
  String get noticeTitle =>
      _t(ar: 'تنبيه حالة التكامل', en: 'Integration Status Notice');
  String get noticeBody => _t(
    ar: 'لم يتم ربط Firebase أو تفعيل إرسال SMS بعد. يتم ذلك في المرحلتين 4 و5 وفق نظام المراحل.',
    en: 'Firebase and native SMS delivery are not configured yet. They are scheduled for Stages 4 and 5.',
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
    ar: 'الربط الحي مع Firebase وإرسال SMS الحقيقي محظوران (BLOCKED) حتى إكمال المرحلة 4 وتحديد رقم اختبار معتمد.',
    en: 'Live Firebase queue connection and real SMS sending remain BLOCKED until Stage 4 completes and you provide an approved test number.',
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
