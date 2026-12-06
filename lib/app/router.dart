import 'package:go_router/go_router.dart';

import '../features/devices/domain/device_models.dart';
import '../features/discovery/presentation/screens/find_tvs_screen.dart';
import '../features/pairing/presentation/screens/pairing_screen.dart';
import '../features/remote/presentation/screens/remote_screen.dart';
import '../features/settings/presentation/screens/about_privacy_screen.dart';
import '../features/splash/presentation/screens/splash_screen.dart';

/// Declarative GoRouter configuration for Remora.
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/find-tvs',
        builder: (context, state) => const FindTvsScreen(),
      ),
      GoRoute(
        path: '/pairing',
        builder: (context, state) {
          final device = state.extra as DeviceDescriptor;
          return PairingScreen(device: device);
        },
      ),
      GoRoute(
        path: '/remote',
        builder: (context, state) {
          final device = state.extra as DeviceDescriptor;
          return RemoteScreen(device: device);
        },
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AboutPrivacyScreen(),
      ),
    ],
  );
}
