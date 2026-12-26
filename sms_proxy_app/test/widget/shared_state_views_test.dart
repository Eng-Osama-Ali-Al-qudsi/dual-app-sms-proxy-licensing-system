import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/app/localization/app_localizations.dart';
import 'package:sms_proxy_app/src/shared/widgets/app_state_views.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [AppLocalizations.delegate],
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('LoadingStateView displays default localized message', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const LoadingStateView()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading...'), findsOneWidget);
  });

  testWidgets('EmptyStateView displays title, subtitle and action', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const EmptyStateView(
          title: 'Nothing here',
          subtitle: 'Try again later',
          action: Text('Action'),
        ),
      ),
    );
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Try again later'), findsOneWidget);
    expect(find.text('Action'), findsOneWidget);
  });

  testWidgets('ErrorStateView invokes onRetry callback', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      _wrap(
        ErrorStateView(
          message: 'Network unavailable',
          onRetry: () => retried = true,
        ),
      ),
    );

    expect(find.text('Network unavailable'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets('StatusBadge displays label and icon', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const StatusBadge(
          label: 'Ready',
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          icon: Icons.check,
        ),
      ),
    );
    expect(find.text('Ready'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });
}
