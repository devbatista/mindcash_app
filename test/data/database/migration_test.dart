import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/transaction_repository.dart';

/// Esquema exato da versão 5, gerado pelo Drift antes da migração 6.
const _schemaV5 = [
  '''CREATE TABLE "accounts" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "type" TEXT NOT NULL, "initial_balance_cents" INTEGER NOT NULL DEFAULT 0, "is_active" INTEGER NOT NULL DEFAULT 1 CHECK ("is_active" IN (0, 1)), "sync_status" TEXT NOT NULL DEFAULT 'synced', "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)''',
  '''CREATE TABLE "categories" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "type" TEXT NOT NULL, "color_value" INTEGER NULL, "icon_name" TEXT NULL, "is_system" INTEGER NOT NULL DEFAULT 0 CHECK ("is_system" IN (0, 1)), "is_active" INTEGER NOT NULL DEFAULT 1 CHECK ("is_active" IN (0, 1)), "sync_status" TEXT NOT NULL DEFAULT 'synced', "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)''',
  '''CREATE TABLE "transactions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid" TEXT NOT NULL UNIQUE, "type" TEXT NOT NULL, "amount_cents" INTEGER NOT NULL, "description" TEXT NOT NULL, "date" INTEGER NOT NULL, "source_account_id" INTEGER NOT NULL REFERENCES accounts (id), "destination_account_id" INTEGER NULL REFERENCES accounts (id), "category_id" INTEGER NULL REFERENCES categories (id), "note" TEXT NULL, "sync_status" TEXT NOT NULL DEFAULT 'synced', "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)''',
  '''CREATE TABLE "credit_cards" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "limit_cents" INTEGER NOT NULL DEFAULT 0, "closing_day" INTEGER NOT NULL, "due_day" INTEGER NOT NULL, "is_active" INTEGER NOT NULL DEFAULT 1 CHECK ("is_active" IN (0, 1)), "sync_status" TEXT NOT NULL DEFAULT 'synced', "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)''',
  '''CREATE TABLE "invoices" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid" TEXT NOT NULL UNIQUE, "credit_card_id" INTEGER NOT NULL REFERENCES credit_cards (id), "reference_month" INTEGER NOT NULL, "closing_date" INTEGER NOT NULL, "due_date" INTEGER NOT NULL, "total_cents" INTEGER NOT NULL DEFAULT 0, "is_paid" INTEGER NOT NULL DEFAULT 0 CHECK ("is_paid" IN (0, 1)), "paid_at" INTEGER NULL, "sync_status" TEXT NOT NULL DEFAULT 'synced', "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)''',
  '''CREATE TABLE "installments" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid" TEXT NOT NULL UNIQUE, "purchase_uuid" TEXT NOT NULL, "description" TEXT NOT NULL, "total_cents" INTEGER NOT NULL, "amount_cents" INTEGER NOT NULL, "installment_number" INTEGER NOT NULL, "installment_count" INTEGER NOT NULL, "purchase_date" INTEGER NOT NULL, "due_date" INTEGER NOT NULL, "account_id" INTEGER NULL REFERENCES accounts (id), "credit_card_id" INTEGER NULL REFERENCES credit_cards (id), "category_id" INTEGER NULL REFERENCES categories (id), "transaction_id" INTEGER NULL REFERENCES transactions (id), "is_canceled" INTEGER NOT NULL DEFAULT 0 CHECK ("is_canceled" IN (0, 1)), "canceled_at" INTEGER NULL, "sync_status" TEXT NOT NULL DEFAULT 'synced', "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)''',
  '''CREATE TABLE "recurrences" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid" TEXT NOT NULL UNIQUE, "type" TEXT NOT NULL, "amount_cents" INTEGER NOT NULL, "description" TEXT NOT NULL, "day_of_month" INTEGER NOT NULL, "next_due_date" INTEGER NOT NULL, "account_id" INTEGER NOT NULL REFERENCES accounts (id), "category_id" INTEGER NULL REFERENCES categories (id), "note" TEXT NULL, "is_active" INTEGER NOT NULL DEFAULT 1 CHECK ("is_active" IN (0, 1)), "sync_status" TEXT NOT NULL DEFAULT 'synced', "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)''',
  '''CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "user_name" TEXT NOT NULL, "currency_code" TEXT NOT NULL DEFAULT 'BRL', "has_completed_onboarding" INTEGER NOT NULL DEFAULT 0 CHECK ("has_completed_onboarding" IN (0, 1)), "theme_mode" TEXT NOT NULL DEFAULT 'system', "biometric_lock_enabled" INTEGER NOT NULL DEFAULT 0 CHECK ("biometric_lock_enabled" IN (0, 1)), "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL)''',
];

void main() {
  test('migrates v5 database to v6 keeping existing data', () async {
    final database = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final statement in _schemaV5) {
            raw.execute(statement);
          }
          raw.execute(
            "INSERT INTO accounts (id, uuid, name, type, "
            "initial_balance_cents, created_at, updated_at) "
            "VALUES (1, 'account-1', 'Banco', 'checking', 10000, 0, 0)",
          );
          raw.execute(
            "INSERT INTO credit_cards (id, uuid, name, closing_day, due_day, "
            "created_at, updated_at) VALUES (1, 'card-1', 'Nubank', 10, 17, 0, 0)",
          );
          raw.execute(
            "INSERT INTO transactions (id, uuid, type, amount_cents, "
            "description, date, source_account_id, note, created_at, "
            "updated_at) VALUES (7, 'transaction-7', 'expense', 2500, "
            "'Mercado', 1715299200, 1, 'nota', 0, 0)",
          );
          raw.execute(
            "INSERT INTO invoices (id, uuid, credit_card_id, reference_month, "
            "closing_date, due_date, total_cents, is_paid, created_at, "
            "updated_at) VALUES (1, 'invoice-1', 1, 0, 0, 0, 900, 1, 0, 0)",
          );
          raw.execute('PRAGMA user_version = 5');
        },
      ),
    );
    addTearDown(database.close);

    // O esquema migrado tem que ser igual ao de uma instalação nova.
    await database.validateDatabaseSchema();

    final transaction = await TransactionRepository(database).getById(7);
    final invoice = await database.select(database.invoices).getSingle();

    expect(transaction.uuid, 'transaction-7');
    expect(transaction.description, 'Mercado');
    expect(transaction.amountCents, 2500);
    expect(transaction.sourceAccountId, 1);
    expect(transaction.note, 'nota');
    expect(transaction.creditCardId, isNull);
    expect(invoice.totalCents, 900);
    expect(invoice.isPaid, isTrue);
    expect(invoice.paymentTransactionId, isNull);
    expect(
      await TransactionRepository(database).calculateAccountBalance(1),
      7500,
    );

    // Depois da migração, uma despesa no cartão pode ficar sem conta.
    final cardExpense = await TransactionRepository(database).createTransaction(
      type: 'expense',
      amountCents: 1000,
      description: 'Livro',
      date: DateTime(2024, 5, 12),
      creditCardId: 1,
    );
    expect(cardExpense.sourceAccountId, isNull);
    expect(cardExpense.id, 8);
  });
}
