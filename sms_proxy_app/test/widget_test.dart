import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/app/app.dart';
import 'package:sms_proxy_app/src/core/constants/app_constants.dart';

void main() {
  testWidgets(
    'Foundation app starts in Arabic RTL, navigates to settings, and switches to English LTR',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ProviderScope(child: SmsProxyApp()));
      await tester.pumpAndSettle();

      // Default locale is Arabic RTL.
      expect(find.text('لوحة الأساس المعماري'), findsOneWidget);
      expect(find.text(AppConstants.androidApplicationId), findsOneWidget);
      expect(find.text('RTL'), findsOneWidget);

      final arabicDirection = Directionality.of(
        tester.element(find.text('لوحة الأساس المعماري')),
      );
      expect(arabicDirection, TextDirection.rtl);

      // Navigate to Settings via GoRouter.
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.text('الإعدادات'), findsOneWidget);

      // Switch language to English and theme to Dark.
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      final englishDirection = Directionality.of(
        tester.element(find.text('Settings')),
      );
      expect(englishDirection, TextDirection.ltr);

      // Navigate back and confirm English LTR state persists.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Foundation Overview'), findsOneWidget);
      expect(find.text('LTR'), findsOneWidget);
    },
  );
}
