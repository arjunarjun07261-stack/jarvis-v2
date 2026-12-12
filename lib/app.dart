import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

class JarvisV2App extends StatelessWidget {
  const JarvisV2App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JARVIS v2.1',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: SettingsService.instance.onboardingDone
          ? const HomeScreen()
          : const OnboardingScreen(),
    );
  }
}
