import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/screens/home/home_screen.dart';
import 'package:linguavibe/screens/onboarding/onboarding_screen.dart';
import 'package:linguavibe/utils/app_theme.dart';
import 'package:linguavibe/services/database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.light,
      statusBarColor: Colors.transparent,
    ),
  );

  final appProvider = AppProvider();
  await appProvider.init();

  await DatabaseService.getInstance();

  runApp(
    ChangeNotifierProvider<AppProvider>.value(
      value: appProvider,
      child: const LinguavibeApp(),
    ),
  );
}

class LinguavibeApp extends StatelessWidget {
  const LinguavibeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();

    return MaterialApp(
      title: 'Linguavibe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _getThemeMode(appProvider.themeMode),
      home: appProvider.onboardingDone
          ? const HomeScreen()
          : const OnboardingScreen(),
    );
  }

  ThemeMode _getThemeMode(String mode) {
    switch (mode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}