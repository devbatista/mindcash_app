import 'package:drift/drift.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/installment_repository.dart';
import 'package:mindcash_app/data/repositories/transaction_repository.dart';

class CreditCardRepository {
  const CreditCardRepository(this._database);

  final AppDatabase _database;

  Future<CreditCard> createCreditCard({
    required String name,
    required int limitCents,
    required int closingDay,
    required int dueDay,
  }) async {
    _validateCreditCard(
      name: name,
      limitCents: limitCents,
      closingDay: closingDay,
      dueDay: dueDay,
    );

    final now = DateTime.now();
    final id = await _database
        .into(_database.creditCards)
        .insert(
          CreditCardsCompanion.insert(
            uuid: _createUuid('credit-card', now),
            name: name.trim(),
            limitCents: Value(limitCents),
            closingDay: closingDay,
            dueDay: dueDay,
            createdAt: now,
            updatedAt: now,
          ),
        );

    return getById(id);
  }

  Future<CreditCard> getById(int id) {
    return (_database.select(
      _database.creditCards,
    )..where((card) => card.id.equals(id))).getSingle();
  }

  Future<List<CreditCard>> listActiveCreditCards() {
    return (_database.select(_database.creditCards)
          ..where(
            (card) => card.isActive.equals(true) & card.deletedAt.isNull(),
          )
          ..orderBy([(card) => OrderingTerm.asc(card.name)]))
        .get();
  }

  Future<void> updateCreditCard(CreditCard creditCard) {
    _validateCreditCard(
      name: creditCard.name,
      limitCents: creditCard.limitCents,
      closingDay: creditCard.closingDay,
      dueDay: creditCard.dueDay,
    );

    return (_database.update(
      _database.creditCards,
    )..where((card) => card.id.equals(creditCard.id))).write(
      creditCard
          .copyWith(name: creditCard.name.trim(), updatedAt: DateTime.now())
          .toCompanion(false),
    );
  }

  Future<void> deactivateCreditCard(int id) {
    final now = DateTime.now();

    return (_database.update(
      _database.creditCards,
    )..where((card) => card.id.equals(id))).write(
      CreditCardsCompanion(
        isActive: const Value(false),
        updatedAt: Value(now),
        deletedAt: Value(now),
      ),
    );
  }

  Future<CreditCardInvoiceSummary> calculateCurrentInvoice(
    CreditCard creditCard, {
    DateTime? month,
  }) async {
    final period = _buildInvoicePeriod(creditCard, month ?? DateTime.now());
    final launches = await listInvoiceLaunches(creditCard, month: month);
    final installments = await InstallmentRepository(_database)
        .listActiveInstallments(
          creditCardId: creditCard.id,
          startDate: period.startDate,
          endDate: period.endDate,
        );
    final storedInvoice = await _findInvoice(
      creditCard.id,
      period.referenceMonth,
    );
    final transactionTotalCents = launches.fold<int>(
      0,
      (total, transaction) => total + transaction.amountCents,
    );
    final installmentTotalCents = installments.fold<int>(
      0,
      (total, installment) => total + installment.amountCents,
    );

    return CreditCardInvoiceSummary(
      creditCard: creditCard,
      referenceMonth: period.referenceMonth,
      startDate: period.startDate,
      closingDate: period.closingDate,
      dueDate: period.dueDate,
      totalCents: transactionTotalCents + installmentTotalCents,
      launches: launches,
      installments: installments,
      invoice: storedInvoice,
      isPaid: storedInvoice?.isPaid ?? false,
      paidAt: storedInvoice?.paidAt,
    );
  }

  Future<List<Transaction>> listInvoiceLaunches(
    CreditCard creditCard, {
    DateTime? month,
  }) {
    final period = _buildInvoicePeriod(creditCard, month ?? DateTime.now());

    return TransactionRepository(_database).listTransactions(
      startDate: period.startDate,
      endDate: period.endDate,
      type: 'expense',
      creditCardId: creditCard.id,
    );
  }

  /// Paga a fatura do mês com dinheiro da conta [accountId].
  ///
  /// Gera um lançamento `invoice_payment`, que reduz o saldo da conta mas
  /// não entra como despesa (as compras já contaram na data em que foram
  /// feitas). Fatura sem valor é só marcada como paga.
  Future<Invoice> registerInvoicePayment(
    CreditCard creditCard, {
    required int accountId,
    DateTime? month,
    DateTime? paidAt,
  }) async {
    final summary = await calculateCurrentInvoice(creditCard, month: month);
    if (summary.isPaid) {
      throw StateError('Esta fatura já está paga.');
    }

    final now = DateTime.now();
    final paymentDate = paidAt ?? now;

    return _database.transaction(() async {
      int? paymentTransactionId;
      if (summary.totalCents > 0) {
        final payment = await TransactionRepository(_database).createTransaction(
          type: 'invoice_payment',
          amountCents: summary.totalCents,
          description:
              'Fatura ${creditCard.name} ${_formatMonth(summary.referenceMonth)}',
          date: paymentDate,
          sourceAccountId: accountId,
          creditCardId: creditCard.id,
        );
        paymentTransactionId = payment.id;
      }

      final storedInvoice = summary.invoice;
      final int invoiceId;
      if (storedInvoice == null) {
        invoiceId = await _database
            .into(_database.invoices)
            .insert(
              InvoicesCompanion.insert(
                uuid: _createUuid('invoice', now),
                creditCardId: creditCard.id,
                referenceMonth: summary.referenceMonth,
                closingDate: summary.closingDate,
                dueDate: summary.dueDate,
                totalCents: Value(summary.totalCents),
                isPaid: const Value(true),
                paidAt: Value(paymentDate),
                paymentTransactionId: Value(paymentTransactionId),
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        invoiceId = storedInvoice.id;
        await (_database.update(
          _database.invoices,
        )..where((invoice) => invoice.id.equals(invoiceId))).write(
          InvoicesCompanion(
            closingDate: Value(summary.closingDate),
            dueDate: Value(summary.dueDate),
            totalCents: Value(summary.totalCents),
            isPaid: const Value(true),
            paidAt: Value(paymentDate),
            paymentTransactionId: Value(paymentTransactionId),
            updatedAt: Value(now),
          ),
        );
      }

      return (_database.select(
        _database.invoices,
      )..where((invoice) => invoice.id.equals(invoiceId))).getSingle();
    });
  }

  /// Soma das faturas em aberto do cartão até a fatura atual (inclusive):
  /// compras e parcelas do cartão cujas faturas ainda não foram pagas.
  /// Parcelas de faturas futuras ficam de fora.
  Future<int> calculateOpenInvoicesTotal(
    CreditCard creditCard, {
    DateTime? today,
  }) async {
    final currentPeriod = _buildInvoicePeriod(
      creditCard,
      today ?? DateTime.now(),
    );
    final launches = await TransactionRepository(_database).listTransactions(
      endDate: currentPeriod.endDate,
      type: 'expense',
      creditCardId: creditCard.id,
    );
    final installments = await InstallmentRepository(_database)
        .listActiveInstallments(
          creditCardId: creditCard.id,
          endDate: currentPeriod.endDate,
        );
    final paidInvoices =
        await (_database.select(_database.invoices)..where(
              (invoice) =>
                  invoice.creditCardId.equals(creditCard.id) &
                  invoice.deletedAt.isNull() &
                  invoice.isPaid.equals(true),
            ))
            .get();
    final paidMonths = paidInvoices
        .map((invoice) => invoice.referenceMonth)
        .toSet();

    var total = 0;
    for (final launch in launches) {
      if (!paidMonths.contains(_invoiceMonthFor(creditCard, launch.date))) {
        total += launch.amountCents;
      }
    }
    for (final installment in installments) {
      final month = _invoiceMonthFor(creditCard, installment.dueDate);
      if (!paidMonths.contains(month)) {
        total += installment.amountCents;
      }
    }

    return total;
  }

  /// Soma das faturas em aberto de todos os cartões ativos.
  Future<int> calculateAllOpenInvoicesTotal({DateTime? today}) async {
    var total = 0;
    for (final card in await listActiveCreditCards()) {
      total += await calculateOpenInvoicesTotal(card, today: today);
    }

    return total;
  }

  /// Mês de referência da fatura em que cai uma compra feita em [date].
  DateTime _invoiceMonthFor(CreditCard creditCard, DateTime date) {
    final closingDate = _dateWithClampedDay(date, creditCard.closingDay);
    final day = DateTime(date.year, date.month, date.day);

    return day.isAfter(closingDate)
        ? DateTime(date.year, date.month + 1)
        : DateTime(date.year, date.month);
  }

  Future<Invoice?> _findInvoice(int creditCardId, DateTime referenceMonth) {
    return (_database.select(_database.invoices)
          ..where((invoice) => invoice.creditCardId.equals(creditCardId))
          ..where((invoice) => invoice.deletedAt.isNull())
          ..where((invoice) => invoice.referenceMonth.equals(referenceMonth)))
        .getSingleOrNull();
  }

  _InvoicePeriod _buildInvoicePeriod(CreditCard creditCard, DateTime month) {
    final referenceMonth = DateTime(month.year, month.month);
    final previousMonth = DateTime(month.year, month.month - 1);
    final previousClosingDate = _dateWithClampedDay(
      previousMonth,
      creditCard.closingDay,
    );
    final closingDate = _dateWithClampedDay(
      referenceMonth,
      creditCard.closingDay,
    );
    final dueMonth = creditCard.dueDay > creditCard.closingDay
        ? referenceMonth
        : DateTime(month.year, month.month + 1);
    final dueDate = _dateWithClampedDay(dueMonth, creditCard.dueDay);

    return _InvoicePeriod(
      referenceMonth: referenceMonth,
      startDate: previousClosingDate.add(const Duration(days: 1)),
      closingDate: closingDate,
      endDate: closingDate.add(const Duration(days: 1)),
      dueDate: dueDate,
    );
  }

  DateTime _dateWithClampedDay(DateTime month, int day) {
    final lastDay = DateTime(month.year, month.month + 1, 0).day;

    return DateTime(month.year, month.month, day.clamp(1, lastDay));
  }

  void _validateCreditCard({
    required String name,
    required int limitCents,
    required int closingDay,
    required int dueDay,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'O nome do cartão é obrigatório.',
      );
    }

    if (limitCents < 0) {
      throw ArgumentError.value(
        limitCents,
        'limitCents',
        'O limite não pode ser negativo.',
      );
    }

    if (closingDay < 1 || closingDay > 31) {
      throw ArgumentError.value(
        closingDay,
        'closingDay',
        'O dia de fechamento deve estar entre 1 e 31.',
      );
    }

    if (dueDay < 1 || dueDay > 31) {
      throw ArgumentError.value(
        dueDay,
        'dueDay',
        'O dia de vencimento deve estar entre 1 e 31.',
      );
    }
  }

  String _formatMonth(DateTime month) {
    return '${month.month.toString().padLeft(2, '0')}/${month.year}';
  }

  String _createUuid(String prefix, DateTime now) {
    return '$prefix-${now.microsecondsSinceEpoch}';
  }
}

class CreditCardInvoiceSummary {
  const CreditCardInvoiceSummary({
    required this.creditCard,
    required this.referenceMonth,
    required this.startDate,
    required this.closingDate,
    required this.dueDate,
    required this.totalCents,
    required this.launches,
    required this.installments,
    required this.isPaid,
    this.invoice,
    this.paidAt,
  });

  final CreditCard creditCard;
  final DateTime referenceMonth;
  final DateTime startDate;
  final DateTime closingDate;
  final DateTime dueDate;
  final int totalCents;
  final List<Transaction> launches;
  final List<Installment> installments;
  final Invoice? invoice;
  final bool isPaid;
  final DateTime? paidAt;
}

class _InvoicePeriod {
  const _InvoicePeriod({
    required this.referenceMonth,
    required this.startDate,
    required this.closingDate,
    required this.endDate,
    required this.dueDate,
  });

  final DateTime referenceMonth;
  final DateTime startDate;
  final DateTime closingDate;
  final DateTime endDate;
  final DateTime dueDate;
}
