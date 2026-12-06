import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/app/theme/app_theme.dart';
import 'package:remora/features/settings/presentation/screens/about_privacy_screen.dart';

void main() {
  testWidgets('AboutPrivacyScreen renders policy, mic disclosure, and licenses',
      (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const AboutPrivacyScreen(),
      ),
    );

    expect(find.text('About & Privacy'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Microphone Usage'), findsOneWidget);
    expect(find.text('Supported Devices & Limitations'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Open Source Licenses'),
      200,
    );
    expect(find.text('Open Source Licenses'), findsOneWidget);

    await tester.tap(find.text('Open Source Licenses'));
    await tester.pumpAndSettle();

    expect(find.text('Remora'), findsWidgets);
  });
}
