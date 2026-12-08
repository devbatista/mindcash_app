import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/account_repository.dart';
import 'package:mindcash_app/data/repositories/app_settings_repository.dart';
import 'package:mindcash_app/data/repositories/credit_card_repository.dart';
import 'package:mindcash_app/data/repositories/transaction_repository.dart';
import 'package:mindcash_app/domain/models/dashboard_summary.dart';

class DashboardService {
  const DashboardService(this._database);

  final AppDatabase _database;

  Future<DashboardSummary> getSummary({DateTime? month}) async {
    final selectedMonth = month ?? DateTime.now();
    final settings = await AppSettingsRepository(_database).getSettings();
    final transactionRepository = TransactionRepository(_database);

    final accounts = await AccountRepository(_database).listActiveAccounts();
    final balances = await transactionRepository.calculateAccountBalances();
    final projectedBalances = await transactionRepository
        .calculateAccountBalances(projected: true);
    final recentTransactions = await transactionRepository.listTransactions(
      limit: 5,
    );
    final monthlyIncome = await transactionRepository.calculateMonthlyIncome(
      selectedMonth,
    );
    final monthlyExpense = await transactionRepository.calculateMonthlyExpense(
      selectedMonth,
    );
    final expensesByCategory = await transactionRepository
        .sumMonthlyExpensesByCategory(selectedMonth);
    final categories = await _database.select(_database.categories).get();
    final categoriesById = {
      for (final category in categories) category.id: category,
    };

    final accountCards = [
      for (final account in accounts)
        DashboardAccountSummary(
          name: account.name,
          type: account.type,
          balanceCents: balances[account.id] ?? 0,
        ),
    ];
    final accountsBalanceCents = accountCards.fold<int>(
      0,
      (total, account) => total + account.balanceCents,
    );

    return DashboardSummary(
      userName: settings.userName.trim().isEmpty
          ? 'DevBatista'
          : settings.userName,
      monthLabel: _formatMonth(selectedMonth),
      totalBalanceCents: accountsBalanceCents,
      projectedBalanceCents: accounts.fold<int>(
        0,
        (total, account) => total + (projectedBalances[account.id] ?? 0),
      ),
      accountsBalanceCents: accountsBalanceCents,
      // Negativo, como as saídas: é o que se deve nos cartões.
      cardsBalanceCents: -await CreditCardRepository(
        _database,
      ).calculateAllOpenInvoicesTotal(),
      monthlyIncomeCents: monthlyIncome,
      monthlyExpenseCents: -monthlyExpense,
      monthlyResultCents: monthlyIncome - monthlyExpense,
      accountCards: accountCards,
      categoryExpenses: _buildCategoryExpenses(
        totalsByCategoryId: expensesByCategory,
        categoriesById: categoriesById,
      ),
      recentTransactions: recentTransactions.map((transaction) {
        final category = categoriesById[transaction.categoryId];

        return DashboardTransactionSummary(
          description: transaction.description,
          categoryName: transaction.type == 'invoice_payment'
              ? 'Pagamento de fatura'
              : category?.name ?? 'Sem categoria',
          amountCents: transaction.amountCents,
          type: transaction.type,
        );
      }).toList(),
    );
  }

  List<DashboardCategorySummary> _buildCategoryExpenses({
    required Map<int?, int> totalsByCategoryId,
    required Map<int, Category> categoriesById,
  }) {
    final totalExpense = totalsByCategoryId.values.fold<int>(
      0,
      (total, amount) => total + amount,
    );

    if (totalExpense == 0) {
      return [];
    }

    final items = totalsByCategoryId.entries.map((entry) {
      final category = categoriesById[entry.key];

      return DashboardCategorySummary(
        name: category?.name ?? 'Sem categoria',
        percent: ((entry.value / totalExpense) * 100).round(),
        amountCents: entry.value,
        colorValue: category?.colorValue ?? 0xFF9CA3AF,
      );
    }).toList()..sort((a, b) => b.amountCents.compareTo(a.amountCents));

    return items;
  }

  String _formatMonth(DateTime date) {
    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];

    return '${months[date.month - 1]}/${date.year}';
  }
}
