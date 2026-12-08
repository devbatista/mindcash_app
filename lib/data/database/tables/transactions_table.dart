import 'package:drift/drift.dart';
import 'package:mindcash_app/data/database/tables/accounts_table.dart';
import 'package:mindcash_app/data/database/tables/categories_table.dart';
import 'package:mindcash_app/data/database/tables/credit_cards_table.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get uuid => text().unique()();

  TextColumn get type => text().withLength(min: 1, max: 24)();

  IntColumn get amountCents => integer()();

  TextColumn get description => text().withLength(min: 1, max: 140)();

  DateTimeColumn get date => dateTime()();

  /// Conta movimentada. Nula só em despesa feita no cartão de crédito.
  @ReferenceName('sourceTransactions')
  IntColumn get sourceAccountId =>
      integer().nullable().references(Accounts, #id)();

  @ReferenceName('destinationTransactions')
  IntColumn get destinationAccountId =>
      integer().nullable().references(Accounts, #id)();

  /// Cartão da compra (despesa) ou da fatura paga (invoice_payment).
  IntColumn get creditCardId =>
      integer().nullable().references(CreditCards, #id)();

  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();

  TextColumn get note => text().withLength(min: 1, max: 240).nullable()();

  TextColumn get syncStatus => text()
      .withLength(min: 1, max: 24)
      .withDefault(const Constant('synced'))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  DateTimeColumn get deletedAt => dateTime().nullable()();
}
