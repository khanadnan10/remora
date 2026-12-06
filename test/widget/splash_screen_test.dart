import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:remora/app/theme/app_theme.dart';
import 'package:remora/features/splash/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('SplashScreen displays brand and navigates to Find TVs', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(
          path: '/splash',
          builder: (_, __) => const SplashScreen(),
        ),
        GoRoute(
          path: '/find-tvs',
          builder: (_, __) => const Scaffold(body: Text('Find TVs Home')),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.dark(),
        routerConfig: router,
      ),
    );

    expect(find.text('Remora'), findsOneWidget);
    expect(find.text('Wi-Fi TV Remote'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(find.text('Find TVs Home'), findsOneWidget);
  });
}
