import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/services/storage_service.dart';
import 'core/controllers/app_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Habilitar modo Edge-to-Edge para que la barra de notificaciones sea transparente y se adapte al color de la app
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final storage = await StorageService.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppController(storage)),
      ],
      child: const FalStudioApp(),
    ),
  );
}

class FalStudioApp extends StatelessWidget {
  const FalStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appController = context.watch<AppController>();
    final isDark = appController.isDarkMode;

    // Actualizar dinámicamente los íconos y color de la barra de notificaciones según el tema de la app
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );

    return MaterialApp(
      title: 'Fal.ai Studio Multiplataforma',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: appController.themeMode,
      home: const HomeScreen(),
    );
  }
}

