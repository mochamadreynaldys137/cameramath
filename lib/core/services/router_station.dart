import 'package:camera_math/core/theme_default/theme_local.dart';
import 'package:camera_math/ui/camera_screen/camera_screen.dart';
import 'package:camera_math/ui/dashboard_screen/dashboard_screen.dart';
import 'package:camera_math/ui/onboarding_screen/onboarding_screen.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:go_router/go_router.dart';

GoRouter createRouter({required Function(ThemeMode) onThemeChanged}) {
  return GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) =>
            OnboardingScreen(onThemeChanged: onThemeChanged),
      ),
      GoRoute(
        path: '/dashboard',
        name: 'dashboard',
        builder: (context, state) => DashboardScreen(),
      ),
      GoRoute(
        path: '/camera',
        name: 'camera',
        builder: (context, state) => CameraScreen(),
      ),
    ],

    redirect: (context, state) async {
      final done = await ThemeLocal.isOnboardingDone();
      final currentPath = state.uri.toString();

      if (!done && currentPath != '/onboarding') {
        return '/onboarding';
      }

      if (done && currentPath == '/onboarding') {
        return '/dashboard';
      }

      return null;
    },
  );
}
