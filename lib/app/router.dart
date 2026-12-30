import 'package:flutter/material.dart';

import '../features/auth/presentation/home_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/onboarding_screen.dart';
import '../features/auth/presentation/splash_screen.dart';

class Routes {
  static const splash = '/';
  static const login = '/login';
  static const home = '/home';
  static const onboarding = '/onboarding';
}

Route<void> onGenerateRoute(RouteSettings settings) {
  return MaterialPageRoute(
    settings: settings,
    builder: (_) => switch (settings.name) {
      Routes.login => const LoginScreen(),
      Routes.onboarding => const OnboardingScreen(),
      Routes.home => const HomeScreen(),
      _ => const SplashScreen(),
    },
  );
}
