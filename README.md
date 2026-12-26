# Dual-App SMS Proxy & Licensing System

نظام بوابة رسائل وتراخيص مكوّن من تطبيقين، مبني باستخدام **Flutter** و**Android Kotlin** و**Firebase**.

A two-app SMS gateway and licensing system. The gateway phone sends real SMS messages queued by licensed clients through Firebase.

## لقطات الشاشة

| الشاشة الرئيسية | الإعدادات | تشخيص البوابة |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.jpg" width="240" alt="الشاشة الرئيسية"> | <img src="docs/screenshots/settings.jpg" width="240" alt="الإعدادات"> | <img src="docs/screenshots/diagnostics.png" width="240" alt="تشخيص بوابة SMS"> |

> بعض النصوص الظاهرة في اللقطات (مثل "لم يتم ربط Firebase بعد") تعود لمراحل سابقة.

## المكونات

- `sms_proxy_app`: تطبيق البوابة (Android).
- `sms-client`: تطبيق العميل (لم يبدأ بعد).
- `firebase`: قواعد الأمان وبيانات البداية واختبارات القواعد.
- `docs`: التوثيق المعماري وتقارير المراحل.

## حالة المشروع

| المرحلة | الحالة |
|---|---|
| 1–3: البيئة والمعمارية وقواعد العمل | مكتملة |
| 4: إعداد Firebase والأمان | مكتملة، واختُبر الاتصال على جهاز حقيقي |
| 5: بوابة الرسائل | الأجزاء المحلية مكتملة، والربط الحي قيد التنفيذ |
| 6: التفعيل والموافقة على الأجهزة | لم تبدأ |
| 7: تطبيق العميل | لم تبدأ |
| 8: التكامل والاختبار النهائي | لم تبدأ |

لم يُختبر إرسال SMS حقيقية بعد.

## خصائص التصميم

- استدعاء `SmsManager` عبر `MethodChannel("com.sms_proxy/sms")`.
- خدمة خلفية من نوع `specialUse`.
- منع إعادة الإرسال التلقائي عند الشك في أن الرسالة أُرسلت.
- حالة `sent` تعني نجاح `sentIntent`، ولا تعني وصول الرسالة.
- قواعد أمان تمنع الوصول افتراضياً.
- واجهة عربية (RTL) وإنجليزية (LTR).

## التشغيل

تحتاج إلى Flutter وAndroid SDK وهاتف Android بشريحة، ومشروع Firebase خاص بك.

1. فعّل Email/Password، وأنشئ Realtime Database بوضع Locked Mode.
2. انشر القواعد، واستورد `firebase/firebase_rtdb_seed.json` بعد وضع UID المشرف.
3. اربط التطبيق ثم شغّله:

```powershell
cd sms_proxy_app
flutterfire configure
flutter pub get
flutter run
```

الخطوات المفصلة في `docs/firebase/FIREBASE_SETUP.md`.

## الأمان

ملفات `google-services.json` و`firebase_options.dart` و`.firebaserc` غير مرفوعة إلى المستودع، ولا تُرفع كلمات المرور أو أرقام الهواتف الحقيقية.
