import 'package:drift/drift.dart';

class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get userName => text().withLength(min: 0, max: 80)();

  TextColumn get currencyCode =>
      text().withLength(min: 3, max: 3).withDefault(const Constant('BRL'))();

  BoolColumn get hasCompletedOnboarding =>
      boolean().withDefault(const Constant(false))();

  TextColumn get themeMode =>
      text().withLength(min: 4, max: 6).withDefault(const Constant('system'))();

  BoolColumn get biometricLockEnabled =>
      boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();
}
