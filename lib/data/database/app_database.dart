import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:mindcash_app/data/database/database_location.dart';
import 'package:mindcash_app/data/database/tables/accounts_table.dart';
import 'package:mindcash_app/data/database/tables/app_settings_table.dart';
import 'package:mindcash_app/data/database/tables/categories_table.dart';
import 'package:mindcash_app/data/database/tables/credit_cards_table.dart';
import 'package:mindcash_app/data/database/tables/invoices_table.dart';
import 'package:mindcash_app/data/database/tables/installments_table.dart';
import 'package:mindcash_app/data/database/tables/recurrences_table.dart';
import 'package:mindcash_app/data/database/tables/transactions_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    CreditCards,
    Invoices,
    Installments,
    Recurrences,
    AppSettings,
  ],
)
final class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  AppDatabase.defaults() : super(_openPersistentDatabase());

  AppDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) => m.createAll(),
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.createTable(appSettings);
        }
        if (from < 3) {
          await m.addColumn(appSettings, appSettings.hasCompletedOnboarding);
        }
        if (from < 4) {
          await m.addColumn(appSettings, appSettings.themeMode);
        }
        if (from < 5) {
          await m.addColumn(appSettings, appSettings.biometricLockEnabled);
        }
        if (from < 6) {
          // Recria a tabela copiando as linhas: sourceAccountId passa a
          // aceitar nulo (compra no cartão) e entra creditCardId.
          await m.alterTable(
            TableMigration(
              transactions,
              newColumns: [transactions.creditCardId],
            ),
          );
          await m.addColumn(invoices, invoices.paymentTransactionId);
        }
      },
    );
  }
}

QueryExecutor _openPersistentDatabase() {
  return driftDatabase(
    name: 'mindcash',
    native: const DriftNativeOptions(databasePath: resolveDatabasePath),
  );
}
