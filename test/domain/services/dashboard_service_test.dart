import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/account_repository.dart';
import 'package:mindcash_app/data/repositories/category_repository.dart';
import 'package:mindcash_app/data/repositories/credit_card_repository.dart';
import 'package:mindcash_app/data/repositories/installment_repository.dart';
import 'package:mindcash_app/data/repositories/transaction_repository.dart';
import 'package:mindcash_app/domain/services/dashboard_service.dart';

void main() {
  late AppDatabase database;
  late AccountRepository accountRepository;
  late CategoryRepository categoryRepository;
  late TransactionRepository transactionRepository;
  late DashboardService dashboardService;

  setUp(() {
    database = AppDatabase.memory();
    accountRepository = AccountRepository(database);
    categoryRepository = CategoryRepository(database);
    transactionRepository = TransactionRepository(database);
    dashboardService = DashboardService(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('builds dashboard summary from local data', () async {
    final account = await accountRepository.createAccount(
      name: 'Carteira',
      type: 'wallet',
      initialBalanceCents: 10000,
    );
    final category = await categoryRepository.createCategory(
      name: 'Mercado',
      type: 'expense',
      colorValue: 0xFF3563D8,
    );

    await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 50000,
      description: 'Salário',
      date: DateTime(2026, 4, 5),
      sourceAccountId: account.id,
    );
    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 12000,
      description: 'Compra do mês',
      date: DateTime(2026, 4, 6),
      sourceAccountId: account.id,
      categoryId: category.id,
    );

    final summary = await dashboardService.getSummary(month: DateTime(2026, 4));

    expect(summary.totalBalanceCents, 48000);
    expect(summary.accountCards.single.name, 'Carteira');
    expect(summary.accountCards.single.balanceCents, 48000);
    expect(summary.monthlyIncomeCents, 50000);
    expect(summary.monthlyExpenseCents, -12000);
    expect(summary.monthlyResultCents, 38000);
    expect(summary.categoryExpenses.single.name, 'Mercado');
    expect(summary.recentTransactions.first.description, 'Compra do mês');
  });

  test('shows open credit card invoices as cards balance', () async {
    final card = await CreditCardRepository(database).createCreditCard(
      name: 'Nubank',
      limitCents: 500000,
      closingDay: 31,
      dueDay: 10,
    );
    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 15000,
      description: 'Restaurante',
      date: DateTime.now(),
      creditCardId: card.id,
    );

    final summary = await dashboardService.getSummary();

    expect(summary.cardsBalanceCents, -15000);
    expect(summary.totalBalanceCents, 0);
    expect(summary.monthlyExpenseCents, -15000);
  });

  test('shows projected balance with future installments', () async {
    final account = await accountRepository.createAccount(
      name: 'Banco',
      type: 'checking',
      initialBalanceCents: 100000,
    );
    final now = DateTime.now();
    await InstallmentRepository(database).createInstallmentPurchase(
      description: 'Notebook',
      totalCents: 30000,
      installmentCount: 3,
      purchaseDate: DateTime(now.year, now.month, now.day),
      accountId: account.id,
    );

    final summary = await dashboardService.getSummary();

    expect(summary.totalBalanceCents, 90000);
    expect(summary.accountCards.single.balanceCents, 90000);
    expect(summary.projectedBalanceCents, 70000);
  });

  test(
    'shows the 5 newest transactions and month totals by category',
    () async {
      final account = await accountRepository.createAccount(
        name: 'Banco',
        type: 'checking',
      );
      final market = await categoryRepository.createCategory(
        name: 'Mercado',
        type: 'expense',
      );
      final transport = await categoryRepository.createCategory(
        name: 'Transporte',
        type: 'expense',
      );

      for (var day = 1; day <= 7; day++) {
        await transactionRepository.createTransaction(
          type: 'expense',
          amountCents: day * 1000,
          description: 'Gasto $day',
          date: DateTime(2026, 4, day),
          sourceAccountId: account.id,
          categoryId: day.isEven ? market.id : transport.id,
        );
      }
      await transactionRepository.createTransaction(
        type: 'expense',
        amountCents: 500,
        description: 'Sem categoria',
        date: DateTime(2026, 3, 31),
        sourceAccountId: account.id,
      );

      final summary = await dashboardService.getSummary(
        month: DateTime(2026, 4),
      );

      expect(summary.recentTransactions.map((item) => item.description), [
        'Gasto 7',
        'Gasto 6',
        'Gasto 5',
        'Gasto 4',
        'Gasto 3',
      ]);
      expect(summary.monthlyExpenseCents, -28000);
      expect(
        summary.categoryExpenses.map((item) => (item.name, item.amountCents)),
        [('Transporte', 16000), ('Mercado', 12000)],
      );
      expect(summary.categoryExpenses.map((item) => item.percent), [57, 43]);
    },
  );

  test('keeps user name empty when it was not informed', () async {
    final summary = await dashboardService.getSummary(month: DateTime(2026, 4));

    expect(summary.userName, isEmpty);
  });
}
