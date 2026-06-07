import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/screens/phone_screen.dart';
import '../../features/auth/screens/otp_screen.dart';
import '../../features/auth/screens/setup_screen.dart';
import '../../features/driver_application/screens/driver_application_screen.dart';
import '../../features/driver_application/screens/driver_pending_screen.dart';
import '../../features/driver_application/screens/driver_rejected_screen.dart';
import '../../features/shell/driver_shell.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../constants/app_constants.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  debugLogDiagnostics: false,
  routes: [
    // Splash
    GoRoute(
      path: AppRoutes.splash,
      pageBuilder: (context, state) =>
          _noTransitionPage(state: state, child: const SplashScreen()),
    ),

    // Auth
    GoRoute(
      path: AppRoutes.authPhone,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const PhoneScreen()),
    ),
    GoRoute(
      path: AppRoutes.authOtp,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: OtpScreen(phone: state.extra as String? ?? ''),
      ),
    ),
    GoRoute(
      path: AppRoutes.authSetup,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: SetupScreen(phone: state.extra as String? ?? ''),
      ),
    ),

    // Driver Onboarding
    GoRoute(
      path: AppRoutes.driverApplication,
      pageBuilder: (context, state) =>
          _slidePage(state: state, child: const DriverApplicationScreen()),
    ),
    GoRoute(
      path: AppRoutes.driverPending,
      pageBuilder: (context, state) =>
          _noTransitionPage(state: state, child: const DriverPendingScreen()),
    ),
    GoRoute(
      path: AppRoutes.driverRejected,
      pageBuilder: (context, state) => _slidePage(
        state: state,
        child: DriverRejectedScreen(reason: state.extra as String? ?? ''),
      ),
    ),

    // Main App Shell (with bottom nav)
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (context, state) =>
          _noTransitionPage(state: state, child: const DriverShell()),
    ),
  ],
);

Page<void> _noTransitionPage({
  required GoRouterState state,
  required Widget child,
}) {
  return NoTransitionPage<void>(key: state.pageKey, child: child);
}

Page<void> _slidePage({required GoRouterState state, required Widget child}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero)
            .animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 280),
  );
}
