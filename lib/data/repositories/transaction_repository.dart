import 'package:drift/drift.dart';
import 'package:mindcash_app/data/database/app_database.dart';

class TransactionRepository {
  const TransactionRepository(this._database);

  final AppDatabase _database;

  Future<Transaction> createTransaction({
    required String type,
    required int amountCents,
    required String description,
    required DateTime date,
    int? sourceAccountId,
    int? destinationAccountId,
    int? creditCardId,
    int? categoryId,
    String? note,
  }) async {
    _validateTransaction(
      type: type,
      amountCents: amountCents,
      description: description,
      sourceAccountId: sourceAccountId,
      destinationAccountId: destinationAccountId,
      creditCardId: creditCardId,
    );

    final now = DateTime.now();
    final id = await _database
        .into(_database.transactions)
        .insert(
          TransactionsCompanion.insert(
            uuid: _createUuid(now),
            type: type,
            amountCents: amountCents,
            description: description.trim(),
            date: date,
            sourceAccountId: Value.absentIfNull(sourceAccountId),
            destinationAccountId: Value.absentIfNull(destinationAccountId),
            creditCardId: Value.absentIfNull(creditCardId),
            categoryId: Value.absentIfNull(categoryId),
            note: Value.absentIfNull(_nullIfBlank(note)),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return getById(id);
  }

  Future<Transaction> getById(int id) {
    return (_database.select(
      _database.transactions,
    )..where((transaction) => transaction.id.equals(id))).getSingle();
  }

  Future<List<Transaction>> listActiveTransactions() {
    return listTransactions();
  }

  Future<List<Transaction>> listTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? type,
    String? search,
    int? creditCardId,
    int? limit,
  }) {
    final normalizedSearch = search?.trim().toLowerCase();

    return (_database.select(_database.transactions)
          ..where((transaction) => transaction.deletedAt.isNull())
          ..where((transaction) {
            if (startDate == null) {
              return const Constant(true);
            }

            return transaction.date.isBiggerOrEqualValue(startDate);
          })
          ..where((transaction) {
            if (endDate == null) {
              return const Constant(true);
            }

            return transaction.date.isSmallerThanValue(endDate);
          })
          ..where((transaction) {
            if (type == null) {
              return const Constant(true);
            }

            return transaction.type.equals(type);
          })
          ..where((transaction) {
            if (creditCardId == null) {
              return const Constant(true);
            }

            return transaction.creditCardId.equals(creditCardId);
          })
          ..where((transaction) {
            if (normalizedSearch == null || normalizedSearch.isEmpty) {
              return const Constant(true);
            }

            return transaction.description.lower().contains(normalizedSearch);
          })
          ..orderBy([
            (transaction) => OrderingTerm.desc(transaction.date),
            (transaction) => OrderingTerm.desc(transaction.id),
          ])
          // LIMIT -1 no SQLite = sem limite.
          ..limit(limit ?? -1))
        .get();
  }

  Future<List<Transaction>> listTransactionsByDate(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));

    return listTransactions(startDate: start, endDate: end);
  }

  Future<void> updateTransaction(Transaction transaction) {
    return (_database.update(
      _database.transactions,
    )..where((row) => row.id.equals(transaction.id))).write(
      transaction
          .copyWith(
            description: transaction.description.trim(),
            note: Value(_nullIfBlank(transaction.note)),
            updatedAt: DateTime.now(),
          )
          .toCompanion(false),
    );
  }

  Future<void> deactivateTransaction(int id) {
    final now = DateTime.now();

    return _database.transaction(() async {
      await (_database.update(
        _database.transactions,
      )..where((transaction) => transaction.id.equals(id))).write(
        TransactionsCompanion(updatedAt: Value(now), deletedAt: Value(now)),
      );

      // Apagar o pagamento de uma fatura reabre a fatura.
      await (_database.update(
        _database.invoices,
      )..where((invoice) => invoice.paymentTransactionId.equals(id))).write(
        InvoicesCompanion(
          isPaid: const Value(false),
          paidAt: const Value(null),
          paymentTransactionId: const Value(null),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> deleteTransaction(int id) {
    return deactivateTransaction(id);
  }

  Future<Transaction> createTransfer({
    required int amountCents,
    required String description,
    required DateTime date,
    required int sourceAccountId,
    required int destinationAccountId,
    String? note,
  }) {
    return createTransaction(
      type: 'transfer',
      amountCents: amountCents,
      description: description,
      date: date,
      sourceAccountId: sourceAccountId,
      destinationAccountId: destinationAccountId,
      note: note,
    );
  }

  /// Saldo atual: só lançamentos até hoje (inclusive).
  Future<int> calculateAccountBalance(int accountId, {DateTime? today}) async {
    final balances = await calculateAccountBalances(
      today: today,
      accountId: accountId,
    );

    return _balanceOf(balances, accountId);
  }

  /// Saldo previsto: inclui lançamentos futuros (ex.: parcelas a vencer).
  Future<int> calculateProjectedAccountBalance(int accountId) async {
    final balances = await calculateAccountBalances(
      projected: true,
      accountId: accountId,
    );

    return _balanceOf(balances, accountId);
  }

  /// Soma dos saldos atuais das contas ativas.
  Future<int> calculateTotalBalance({DateTime? today}) async {
    return _sumActiveAccounts(await calculateAccountBalances(today: today));
  }

  /// Soma dos saldos previstos das contas ativas.
  Future<int> calculateProjectedTotalBalance() async {
    return _sumActiveAccounts(await calculateAccountBalances(projected: true));
  }

  /// Saldo de cada conta (id -> centavos), calculado no SQLite com duas
  /// agregações em vez de carregar as transações:
  /// - pela conta de origem: + receita; - despesa, transferência e
  ///   pagamento de fatura;
  /// - pela conta de destino: + transferência recebida.
  ///
  /// Sem [projected], só entram lançamentos até o fim do dia de hoje.
  Future<Map<int, int>> calculateAccountBalances({
    DateTime? today,
    bool projected = false,
    int? accountId,
  }) async {
    final accountsQuery = _database.select(_database.accounts);
    if (accountId != null) {
      accountsQuery.where((account) => account.id.equals(accountId));
    }
    final balances = {
      for (final account in await accountsQuery.get())
        account.id: account.initialBalanceCents,
    };

    final transactions = _database.transactions;
    final endDate = projected ? null : _endOfDay(today ?? DateTime.now());
    Expression<bool> activeUntilEnd() {
      final active = transactions.deletedAt.isNull();
      return endDate == null
          ? active
          : active & transactions.date.isSmallerThanValue(endDate);
    }

    final signedAmount = CaseWhenExpression<int>(
      cases: [
        CaseWhen(
          transactions.type.equals('income'),
          then: transactions.amountCents,
        ),
      ],
      orElse: transactions.amountCents * const Constant(-1),
    ).sum();
    final bySource = _database.selectOnly(transactions)
      ..addColumns([transactions.sourceAccountId, signedAmount])
      ..where(
        activeUntilEnd() &
            transactions.type.isIn(_sourceAccountTypes) &
            (accountId == null
                ? transactions.sourceAccountId.isNotNull()
                : transactions.sourceAccountId.equals(accountId)),
      )
      ..groupBy([transactions.sourceAccountId]);

    final receivedAmount = transactions.amountCents.sum();
    final byDestination = _database.selectOnly(transactions)
      ..addColumns([transactions.destinationAccountId, receivedAmount])
      ..where(
        activeUntilEnd() &
            transactions.type.equals('transfer') &
            (accountId == null
                ? transactions.destinationAccountId.isNotNull()
                : transactions.destinationAccountId.equals(accountId)),
      )
      ..groupBy([transactions.destinationAccountId]);

    for (final row in await bySource.get()) {
      _addTo(
        balances,
        row.read(transactions.sourceAccountId),
        row.read(signedAmount),
      );
    }
    for (final row in await byDestination.get()) {
      _addTo(
        balances,
        row.read(transactions.destinationAccountId),
        row.read(receivedAmount),
      );
    }

    return balances;
  }

  Future<int> calculateMonthlyIncome(DateTime month) {
    return _sumMonth(month, type: 'income');
  }

  Future<int> calculateMonthlyExpense(DateTime month) {
    return _sumMonth(month, type: 'expense');
  }

  Future<int> calculateMonthlyResult(DateTime month) async {
    final income = await calculateMonthlyIncome(month);
    final expense = await calculateMonthlyExpense(month);

    return income - expense;
  }

  /// Total de despesas do mês por categoria (null = sem categoria).
  Future<Map<int?, int>> sumMonthlyExpensesByCategory(DateTime month) async {
    final transactions = _database.transactions;
    final total = transactions.amountCents.sum();
    final query = _database.selectOnly(transactions)
      ..addColumns([transactions.categoryId, total])
      ..where(_monthFilter(month) & transactions.type.equals('expense'))
      ..groupBy([transactions.categoryId]);

    return {
      for (final row in await query.get())
        row.read(transactions.categoryId): row.read(total) ?? 0,
    };
  }

  Future<int> _sumMonth(DateTime month, {required String type}) async {
    final transactions = _database.transactions;
    final total = transactions.amountCents.sum();
    final query = _database.selectOnly(transactions)
      ..addColumns([total])
      ..where(_monthFilter(month) & transactions.type.equals(type));

    return (await query.getSingle()).read(total) ?? 0;
  }

  Expression<bool> _monthFilter(DateTime month) {
    final transactions = _database.transactions;

    return transactions.deletedAt.isNull() &
        transactions.date.isBiggerOrEqualValue(
          DateTime(month.year, month.month),
        ) &
        transactions.date.isSmallerThanValue(
          DateTime(month.year, month.month + 1),
        );
  }

  int _balanceOf(Map<int, int> balances, int accountId) {
    final balance = balances[accountId];
    if (balance == null) {
      throw StateError('Conta $accountId não encontrada.');
    }

    return balance;
  }

  Future<int> _sumActiveAccounts(Map<int, int> balances) async {
    final accounts =
        await (_database.select(_database.accounts)..where(
              (account) =>
                  account.isActive.equals(true) & account.deletedAt.isNull(),
            ))
            .get();

    return accounts.fold<int>(
      0,
      (total, account) => total + (balances[account.id] ?? 0),
    );
  }

  void _addTo(Map<int, int> balances, int? accountId, int? amount) {
    if (accountId == null || amount == null) {
      return;
    }

    final current = balances[accountId];
    if (current != null) {
      balances[accountId] = current + amount;
    }
  }

  DateTime _endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day + 1);
  }

  void _validateTransaction({
    required String type,
    required int amountCents,
    required String description,
    required int? sourceAccountId,
    required int? destinationAccountId,
    required int? creditCardId,
  }) {
    if (amountCents <= 0) {
      throw ArgumentError.value(
        amountCents,
        'amountCents',
        'O valor deve ser maior que zero.',
      );
    }

    if (description.trim().isEmpty) {
      throw ArgumentError.value(
        description,
        'description',
        'A descrição é obrigatória.',
      );
    }

    if (type == 'transfer' && destinationAccountId == null) {
      throw ArgumentError('Transferência precisa de uma conta de destino.');
    }

    if (type == 'transfer' && destinationAccountId == sourceAccountId) {
      throw ArgumentError(
        'A conta de destino deve ser diferente da conta de origem.',
      );
    }

    if (type == 'expense') {
      if ((sourceAccountId == null) == (creditCardId == null)) {
        throw ArgumentError('Informe uma conta ou um cartão para a despesa.');
      }
      return;
    }

    if (sourceAccountId == null) {
      throw ArgumentError('Informe a conta do lançamento.');
    }

    if (type == 'invoice_payment' && creditCardId == null) {
      throw ArgumentError('Pagamento de fatura precisa do cartão.');
    }

    if (type != 'invoice_payment' && creditCardId != null) {
      throw ArgumentError('Só despesas podem ser lançadas no cartão.');
    }
  }

  String _createUuid(DateTime now) {
    return 'transaction-${now.microsecondsSinceEpoch}';
  }

  String? _nullIfBlank(String? value) {
    final trimmed = value?.trim();

    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    return trimmed;
  }
}

const _sourceAccountTypes = [
  'income',
  'expense',
  'transfer',
  'invoice_payment',
];
