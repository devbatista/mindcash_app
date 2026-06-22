import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/app_settings_repository.dart';

void main() {
  late AppDatabase database;
  late AppSettingsRepository repository;

  setUp(() {
    database = AppDatabase.memory();
    repository = AppSettingsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('creates default settings when none exist', () async {
    final settings = await repository.getSettings();

    expect(settings.userName, isEmpty);
    expect(settings.currencyCode, 'BRL');
    expect(settings.hasCompletedOnboarding, isFalse);
    expect(settings.themeMode, 'system');
    expect(settings.biometricLockEnabled, isFalse);
  });

  test('updates user name and currency', () async {
    await repository.updateSettings(userName: 'Rafael', currencyCode: 'BRL');

    final settings = await repository.getSettings();

    expect(settings.userName, 'Rafael');
    expect(settings.currencyCode, 'BRL');
  });

  test('updates theme mode', () async {
    await repository.updateThemeMode('dark');

    final settings = await repository.getSettings();

    expect(settings.themeMode, 'dark');
  });

  test('updates biometric lock preference', () async {
    await repository.updateBiometricLockEnabled(true);

    final settings = await repository.getSettings();

    expect(settings.biometricLockEnabled, isTrue);
  });

  test('marks onboarding as completed', () async {
    await repository.completeOnboarding(
      userName: 'Rafael',
      currencyCode: 'BRL',
    );

    final settings = await repository.getSettings();

    expect(settings.userName, 'Rafael');
    expect(settings.hasCompletedOnboarding, isTrue);
  });
}
