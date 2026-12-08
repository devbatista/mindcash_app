import 'package:flutter/material.dart';
import 'package:mindcash_app/core/theme/app_theme.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/app_settings_repository.dart';
import 'package:mindcash_app/data/services/backup_file_service.dart';
import 'package:mindcash_app/presentation/app/app_dependencies.dart';
import 'package:mindcash_app/presentation/screens/app_lock_screen.dart';
import 'package:mindcash_app/presentation/screens/app_startup_screen.dart';

class MindCashApp extends StatefulWidget {
  const MindCashApp({
    required this.database,
    this.backupFiles = const BackupFileService(),
    super.key,
  });

  final AppDatabase database;
  final BackupFileService backupFiles;

  @override
  State<MindCashApp> createState() => _MindCashAppState();
}

class _MindCashAppState extends State<MindCashApp> {
  var _themeMode = ThemeMode.system;
  var _biometricLockEnabled = false;
  var _didLoadPreferences = false;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
  }

  @override
  Widget build(BuildContext context) {
    final Widget home;
    if (_didLoadPreferences) {
      final startup = AppStartupScreen(
        onThemeModeChanged: _setThemeMode,
        onBiometricLockChanged: _setBiometricLockEnabled,
      );
      home = _biometricLockEnabled ? AppLockScreen(child: startup) : startup;
    } else {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return AppDependencies(
      database: widget.database,
      backupFiles: widget.backupFiles,
      child: MaterialApp(
        title: 'MindCash',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: _themeMode,
        home: home,
      ),
    );
  }

  Future<void> _loadThemeMode() async {
    final settings = await AppSettingsRepository(widget.database).getSettings();

    if (!mounted) {
      return;
    }

    setState(() {
      _themeMode = _themeModeFromValue(settings.themeMode);
      _biometricLockEnabled = settings.biometricLockEnabled;
      _didLoadPreferences = true;
    });
  }

  Future<void> _setThemeMode(ThemeMode themeMode) async {
    setState(() => _themeMode = themeMode);
    await AppSettingsRepository(
      widget.database,
    ).updateThemeMode(_themeModeToValue(themeMode));
  }

  Future<void> _setBiometricLockEnabled(bool enabled) async {
    setState(() => _biometricLockEnabled = enabled);
    await AppSettingsRepository(
      widget.database,
    ).updateBiometricLockEnabled(enabled);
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
