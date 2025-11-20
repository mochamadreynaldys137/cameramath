import 'package:flutter/material.dart';
import 'package:camera_math/core/theme_default/main_theme.dart';
import 'package:camera_math/core/theme_default/theme_local.dart';
import 'package:camera_math/core/services/router_station.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;
  late final router = createRouter(
    onThemeChanged: (mode) => setState(() => _themeMode = mode),
  );

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final mode = await ThemeLocal.getThemeMode();
    setState(() => _themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: MainTheme.light,
      darkTheme: MainTheme.dark,
      themeMode: _themeMode,
    );
  }
}
