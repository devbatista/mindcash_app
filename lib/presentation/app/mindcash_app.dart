import 'package:flutter/material.dart';
import 'package:mindcash_app/core/theme/app_theme.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/app_settings_repository.dart';
import 'package:mindcash_app/presentation/app/app_dependencies.dart';
import 'package:mindcash_app/presentation/screens/app_startup_screen.dart';

class MindCashApp extends StatefulWidget {
  const MindCashApp({required this.database, super.key});

  final AppDatabase database;

  @override
  State<MindCashApp> createState() => _MindCashAppState();
}

class _MindCashAppState extends State<MindCashApp> {
  var _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
  }

  @override
  Widget build(BuildContext context) {
    return AppDependencies(
      database: widget.database,
      child: MaterialApp(
        title: 'MindCash',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: _themeMode,
        home: AppStartupScreen(onThemeModeChanged: _setThemeMode),
      ),
    );
  }

  Future<void> _loadThemeMode() async {
    final settings = await AppSettingsRepository(widget.database).getSettings();

    if (!mounted) {
      return;
    }

    setState(() => _themeMode = _themeModeFromValue(settings.themeMode));
  }

  Future<void> _setThemeMode(ThemeMode themeMode) async {
    setState(() => _themeMode = themeMode);
    await AppSettingsRepository(
      widget.database,
    ).updateThemeMode(_themeModeToValue(themeMode));
  }

  ThemeMode _themeModeFromValue(String value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  String _themeModeToValue(ThemeMode themeMode) {
    return switch (themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}
