import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/account_repository.dart';
import 'package:mindcash_app/data/repositories/category_repository.dart';
import 'package:mindcash_app/data/repositories/credit_card_repository.dart';
import 'package:mindcash_app/data/repositories/transaction_repository.dart';

void main() {
  late AppDatabase database;
  late AccountRepository accountRepository;
  late CategoryRepository categoryRepository;
  late TransactionRepository transactionRepository;

  setUp(() {
    database = AppDatabase.memory();
    accountRepository = AccountRepository(database);
    categoryRepository = CategoryRepository(database);
    transactionRepository = TransactionRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('creates and lists active transactions', () async {
    final account = await accountRepository.createAccount(
      name: 'Carteira',
      type: 'wallet',
    );
    final category = await categoryRepository.createCategory(
      name: 'Mercado',
      type: 'expense',
    );

    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 8790,
      description: 'Compra do mês',
      date: DateTime(2026, 4, 29),
      sourceAccountId: account.id,
      categoryId: category.id,
    );

    final transactions = await transactionRepository.listActiveTransactions();

    expect(transactions, hasLength(1));
    expect(transactions.single.type, 'expense');
    expect(transactions.single.amountCents, 8790);
    expect(transactions.single.description, 'Compra do mês');
    expect(transactions.single.sourceAccountId, account.id);
    expect(transactions.single.categoryId, category.id);
  });

  test('deactivates transaction without hard delete', () async {
    final account = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
    );
    final transaction = await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 500000,
      description: 'Salário',
      date: DateTime(2026, 4, 29),
      sourceAccountId: account.id,
    );

    await transactionRepository.deactivateTransaction(transaction.id);

    final activeTransactions = await transactionRepository
        .listActiveTransactions();
    final storedTransaction = await transactionRepository.getById(
      transaction.id,
    );

    expect(activeTransactions, isEmpty);
    expect(storedTransaction.deletedAt, isNotNull);
  });

  test('filters transactions by date, type and description', () async {
    final account = await accountRepository.createAccount(
      name: 'Carteira',
      type: 'wallet',
    );

    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 1200,
      description: 'Café',
      date: DateTime(2026, 4, 29, 9),
      sourceAccountId: account.id,
    );
    await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 10000,
      description: 'Freelance',
      date: DateTime(2026, 4, 30, 14),
      sourceAccountId: account.id,
    );

    final byDate = await transactionRepository.listTransactionsByDate(
      DateTime(2026, 4, 29),
    );
    final byType = await transactionRepository.listTransactions(type: 'income');
    final byDescription = await transactionRepository.listTransactions(
      search: 'café',
    );

    expect(byDate.map((transaction) => transaction.description), ['Café']);
    expect(byType.map((transaction) => transaction.description), ['Freelance']);
    expect(byDescription.map((transaction) => transaction.description), [
      'Café',
    ]);
  });

  test('calculates account balance and total balance', () async {
    final wallet = await accountRepository.createAccount(
      name: 'Carteira',
      type: 'wallet',
      initialBalanceCents: 5000,
    );
    final checking = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
      initialBalanceCents: 10000,
    );

    await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 20000,
      description: 'Salário',
      date: DateTime(2026, 4, 1),
      sourceAccountId: checking.id,
    );
    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 3500,
      description: 'Mercado',
      date: DateTime(2026, 4, 2),
      sourceAccountId: checking.id,
    );
    await transactionRepository.createTransfer(
      amountCents: 2500,
      description: 'Saque',
      date: DateTime(2026, 4, 3),
      sourceAccountId: checking.id,
      destinationAccountId: wallet.id,
    );

    final walletBalance = await transactionRepository.calculateAccountBalance(
      wallet.id,
    );
    final checkingBalance = await transactionRepository.calculateAccountBalance(
      checking.id,
    );
    final totalBalance = await transactionRepository.calculateTotalBalance();

    expect(walletBalance, 7500);
    expect(checkingBalance, 24000);
    expect(totalBalance, 31500);
  });

  test('calculates monthly income, expense and result', () async {
    final account = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
    );

    await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 100000,
      description: 'Salário',
      date: DateTime(2026, 4, 5),
      sourceAccountId: account.id,
    );
    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 25000,
      description: 'Aluguel',
      date: DateTime(2026, 4, 6),
      sourceAccountId: account.id,
    );
    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 10000,
      description: 'Mercado',
      date: DateTime(2026, 5, 1),
      sourceAccountId: account.id,
    );

    final income = await transactionRepository.calculateMonthlyIncome(
      DateTime(2026, 4),
    );
    final expense = await transactionRepository.calculateMonthlyExpense(
      DateTime(2026, 4),
    );
    final result = await transactionRepository.calculateMonthlyResult(
      DateTime(2026, 4),
    );

    expect(income, 100000);
    expect(expense, 25000);
    expect(result, 75000);
  });

  test('creates transfer between accounts and updates both balances', () async {
    final checking = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
      initialBalanceCents: 100000,
    );
    final wallet = await accountRepository.createAccount(
      name: 'Carteira',
      type: 'wallet',
      initialBalanceCents: 10000,
    );

    final transfer = await transactionRepository.createTransfer(
      amountCents: 25000,
      description: 'Saque',
      date: DateTime(2026, 4, 20),
      sourceAccountId: checking.id,
      destinationAccountId: wallet.id,
    );

    final checkingBalance = await transactionRepository.calculateAccountBalance(
      checking.id,
    );
    final walletBalance = await transactionRepository.calculateAccountBalance(
      wallet.id,
    );
    final totalBalance = await transactionRepository.calculateTotalBalance();

    expect(transfer.type, 'transfer');
    expect(transfer.sourceAccountId, checking.id);
    expect(transfer.destinationAccountId, wallet.id);
    expect(checkingBalance, 75000);
    expect(walletBalance, 35000);
    expect(totalBalance, 110000);
  });

  test('requires destination account for transfers', () async {
    final account = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
    );

    expect(
      () => transactionRepository.createTransaction(
        type: 'transfer',
        amountCents: 1000,
        description: 'Transferência',
        date: DateTime(2026, 4, 29),
        sourceAccountId: account.id,
      ),
      throwsArgumentError,
    );
  });

  test('validates account or credit card by transaction type', () async {
    final account = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
    );
    final card = await CreditCardRepository(database).createCreditCard(
      name: 'Nubank',
      limitCents: 100000,
      closingDay: 10,
      dueDay: 17,
    );

    Future<Transaction> create(String type, {int? accountId, int? cardId}) {
      return transactionRepository.createTransaction(
        type: type,
        amountCents: 1000,
        description: 'Teste',
        date: DateTime(2026, 4, 29),
        sourceAccountId: accountId,
        creditCardId: cardId,
      );
    }

    final cardExpense = await create('expense', cardId: card.id);
    expect(cardExpense.creditCardId, card.id);
    expect(cardExpense.sourceAccountId, isNull);

    expect(() => create('expense'), throwsArgumentError);
    expect(
      () => create('expense', accountId: account.id, cardId: card.id),
      throwsArgumentError,
    );
    expect(() => create('income', cardId: card.id), throwsArgumentError);
    expect(
      () => create('income', accountId: account.id, cardId: card.id),
      throwsArgumentError,
    );
    expect(
      () => create('invoice_payment', accountId: account.id),
      throwsArgumentError,
    );
  });

  test(
    'card expense counts in month totals but not in account balance',
    () async {
      final account = await accountRepository.createAccount(
        name: 'Conta corrente',
        type: 'checking',
        initialBalanceCents: 50000,
      );
      final card = await CreditCardRepository(database).createCreditCard(
        name: 'Nubank',
        limitCents: 100000,
        closingDay: 10,
        dueDay: 17,
      );

      await transactionRepository.createTransaction(
        type: 'expense',
        amountCents: 12000,
        description: 'Restaurante',
        date: DateTime(2026, 4, 8),
        creditCardId: card.id,
      );

      expect(
        await transactionRepository.calculateAccountBalance(account.id),
        50000,
      );
      expect(await transactionRepository.calculateTotalBalance(), 50000);
      expect(
        await transactionRepository.calculateMonthlyExpense(DateTime(2026, 4)),
        12000,
      );
    },
  );

  test(
    'current balance ignores future transactions; projected includes',
    () async {
      final account = await accountRepository.createAccount(
        name: 'Conta corrente',
        type: 'checking',
        initialBalanceCents: 100000,
      );
      final today = DateTime(2026, 4, 15);

      await transactionRepository.createTransaction(
        type: 'expense',
        amountCents: 10000,
        description: 'Hoje à noite',
        date: DateTime(2026, 4, 15, 22, 30),
        sourceAccountId: account.id,
      );
      await transactionRepository.createTransaction(
        type: 'expense',
        amountCents: 30000,
        description: 'Parcela futura',
        date: DateTime(2026, 4, 16),
        sourceAccountId: account.id,
      );

      expect(
        await transactionRepository.calculateAccountBalance(
          account.id,
          today: today,
        ),
        90000,
      );
      expect(
        await transactionRepository.calculateTotalBalance(today: today),
        90000,
      );
      expect(
        await transactionRepository.calculateProjectedAccountBalance(
          account.id,
        ),
        60000,
      );
      expect(
        await transactionRepository.calculateProjectedTotalBalance(),
        60000,
      );
    },
  );

  test('rejects transfer to the same account', () async {
    final account = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
    );

    expect(
      () => transactionRepository.createTransfer(
        amountCents: 1000,
        description: 'Transferência',
        date: DateTime(2026, 4, 29),
        sourceAccountId: account.id,
        destinationAccountId: account.id,
      ),
      throwsArgumentError,
    );
    expect(await transactionRepository.listTransactions(), isEmpty);
  });

  test(
    'SQL balances match the per-transaction reference on random data',
    () async {
      final random = Random(42);
      final today = DateTime(2026, 6, 15);
      final accounts = [
        for (var index = 0; index < 4; index++)
          await accountRepository.createAccount(
            name: 'Conta $index',
            type: 'checking',
            initialBalanceCents: random.nextInt(100000),
          ),
      ];
      await accountRepository.deactivateAccount(accounts.last.id);
      final card = await CreditCardRepository(database).createCreditCard(
        name: 'Cartão',
        limitCents: 100000,
        closingDay: 10,
        dueDay: 17,
      );

      for (var index = 0; index < 300; index++) {
        final source = accounts[random.nextInt(accounts.length)].id;
        final others = accounts
            .where((account) => account.id != source)
            .toList();
        final date = today.add(Duration(days: random.nextInt(120) - 90));
        final kind = random.nextInt(5);
        final transaction = await transactionRepository.createTransaction(
          type: const [
            'income',
            'expense',
            'transfer',
            'invoice_payment',
            'expense',
          ][kind],
          amountCents: random.nextInt(50000) + 1,
          description: 'Lançamento $index',
          date: date,
          sourceAccountId: kind == 4 ? null : source,
          destinationAccountId: kind == 2
              ? others[random.nextInt(others.length)].id
              : null,
          creditCardId: kind >= 3 ? card.id : null,
        );
        if (random.nextInt(10) == 0) {
          await transactionRepository.deactivateTransaction(transaction.id);
        }
      }

      // Regra antiga, lançamento a lançamento, como referência.
      Future<int> referenceBalance(Account account, {DateTime? endDate}) async {
        final transactions = await transactionRepository.listTransactions(
          endDate: endDate,
        );
        var balance = account.initialBalanceCents;
        for (final transaction in transactions) {
          final fromAccount = transaction.sourceAccountId == account.id;
          switch (transaction.type) {
            case 'income' when fromAccount:
              balance += transaction.amountCents;
            case 'expense' || 'invoice_payment' when fromAccount:
              balance -= transaction.amountCents;
            case 'transfer':
              if (fromAccount) {
                balance -= transaction.amountCents;
              }
              if (transaction.destinationAccountId == account.id) {
                balance += transaction.amountCents;
              }
          }
        }

        return balance;
      }

      final endOfToday = DateTime(2026, 6, 16);
      final current = await transactionRepository.calculateAccountBalances(
        today: today,
      );
      final projected = await transactionRepository.calculateAccountBalances(
        projected: true,
      );
      var activeTotal = 0;
      var activeProjectedTotal = 0;

      for (final account in accounts) {
        final expected = await referenceBalance(account, endDate: endOfToday);
        final expectedProjected = await referenceBalance(account);
        expect(current[account.id], expected);
        expect(projected[account.id], expectedProjected);
        expect(
          await transactionRepository.calculateAccountBalance(
            account.id,
            today: today,
          ),
          expected,
        );
        if (account.id != accounts.last.id) {
          activeTotal += expected;
          activeProjectedTotal += expectedProjected;
        }
      }

      expect(
        await transactionRepository.calculateTotalBalance(today: today),
        activeTotal,
      );
      expect(
        await transactionRepository.calculateProjectedTotalBalance(),
        activeProjectedTotal,
      );
    },
  );

  test('gives each new record its own UUID v4', () async {
    final account = await accountRepository.createAccount(
      name: 'Conta corrente',
      type: 'checking',
    );
    final first = await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 1000,
      description: 'Um',
      date: DateTime(2026, 4, 1),
      sourceAccountId: account.id,
    );
    final second = await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 1000,
      description: 'Dois',
      date: DateTime(2026, 4, 1),
      sourceAccountId: account.id,
    );
    final uuidV4 = RegExp(r'^[0-9a-f-]{36}$');

    expect(account.uuid, matches(uuidV4));
    expect(first.uuid, matches(uuidV4));
    expect(second.uuid, isNot(first.uuid));
  });
}
