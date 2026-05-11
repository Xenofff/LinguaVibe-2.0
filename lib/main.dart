import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

// Переходим на полные Package-импорты для стабильности сборки
import 'package:linguavibe/providers/app_provider.dart';
import 'package:linguavibe/screens/home/home_screen.dart';
import 'package:linguavibe/screens/onboarding/onboarding_screen.dart';
import 'package:linguavibe/utils/app_theme.dart';
import 'package:linguavibe/services/database_service.dart';

void main() async {
  // 1. Обязательная привязка для асинхронных методов
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Настройка статус-бара
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.light,
      statusBarColor: Colors.transparent,
    ),
  );

  // 3. Предварительная инициализация базы данных
  // Это предотвратит ошибки "Database not initialized" в экранах
  await DatabaseService.getInstance();

  // 4. Инициализация провайдера настроек
  final appProvider = AppProvider();
  await appProvider.init();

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
    // Слушаем изменения темы через провайдер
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