import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mindcash_app/core/theme/app_colors.dart';
import 'package:mindcash_app/core/utils/money_formatter.dart';
import 'package:mindcash_app/domain/models/dashboard_summary.dart';
import 'package:mindcash_app/presentation/widgets/empty_state.dart';
import 'package:mindcash_app/presentation/widgets/transaction_list_item.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.summary,
    required this.selectedMonth,
    required this.onMonthChanged,
    required this.onShowAllTransactions,
    super.key,
  });

  final DashboardSummary summary;
  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final VoidCallback onShowAllTransactions;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  var _isBalanceVisible = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
      children: [
        _GreetingHeader(userName: widget.summary.userName),
        const SizedBox(height: 28),
        Text(
          'Visão geral',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        _BalanceCard(
          summary: widget.summary,
          isVisible: _isBalanceVisible,
          onVisibilityChanged: () {
            setState(() => _isBalanceVisible = !_isBalanceVisible);
          },
        ),
        const SizedBox(height: 26),
        _MonthSummary(
          summary: widget.summary,
          selectedMonth: widget.selectedMonth,
          onMonthChanged: widget.onMonthChanged,
          isBalanceVisible: _isBalanceVisible,
        ),
        const SizedBox(height: 30),
        _AccountsSection(
          accounts: widget.summary.accountCards,
          isBalanceVisible: _isBalanceVisible,
        ),
        const SizedBox(height: 30),
        _CategorySection(
          items: widget.summary.categoryExpenses,
          onShowAllTransactions: widget.onShowAllTransactions,
        ),
        const SizedBox(height: 30),
        _RecentTransactionsSection(
          transactions: widget.summary.recentTransactions,
          isBalanceVisible: _isBalanceVisible,
        ),
      ],
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.userName});

  final String userName;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Text(
      userName.isEmpty ? 'Olá!' : 'Olá, $userName',
      style: TextStyle(
        fontSize: 28,
        height: 1.2,
        fontWeight: FontWeight.w900,
        color: colors.textPrimary,
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.summary,
    required this.isVisible,
    required this.onVisibilityChanged,
  });

  final DashboardSummary summary;
  final bool isVisible;
  final VoidCallback onVisibilityChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.primaryShadow,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Saldo total',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                onPressed: onVisibilityChanged,
                tooltip: isVisible ? 'Ocultar valores' : 'Mostrar valores',
                color: Colors.white,
                icon: Icon(
                  isVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _formatMoney(summary.totalBalanceCents, isVisible),
            style: const TextStyle(
              fontSize: 34,
              height: 1.1,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          if (summary.projectedBalanceCents != summary.totalBalanceCents) ...[
            const SizedBox(height: 6),
            Text(
              'Previsto com lançamentos futuros: '
              '${_formatMoney(summary.projectedBalanceCents, isVisible)}',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: _BalanceBreakdown(
                  label: 'Contas',
                  value: _formatMoney(summary.accountsBalanceCents, isVisible),
                ),
              ),
              Expanded(
                child: _BalanceBreakdown(
                  label: 'Cartões',
                  value: _formatMoney(summary.cardsBalanceCents, isVisible),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceBreakdown extends StatelessWidget {
  const _BalanceBreakdown({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: colors.primarySoft,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _MonthSummary extends StatelessWidget {
  const _MonthSummary({
    required this.summary,
    required this.selectedMonth,
    required this.onMonthChanged,
    required this.isBalanceVisible,
  });

  final DashboardSummary summary;
  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final bool isBalanceVisible;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Resumo do mês',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _showMonthSelector(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      summary.monthLabel,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.keyboard_arrow_down, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: colors.shadow,
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              _SummaryRow(
                label: 'Receitas',
                value: _formatMoney(
                  summary.monthlyIncomeCents,
                  isBalanceVisible,
                ),
                valueColor: colors.income,
              ),
              const _Divider(),
              _SummaryRow(
                label: 'Despesas',
                value: _formatMoney(
                  summary.monthlyExpenseCents,
                  isBalanceVisible,
                ),
                valueColor: colors.expense,
              ),
              const _Divider(),
              _SummaryRow(
                label: 'Resultado',
                value: _formatMoney(
                  summary.monthlyResultCents,
                  isBalanceVisible,
                ),
                valueColor: summary.monthlyResultCents >= 0
                    ? colors.income
                    : colors.expense,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showMonthSelector(BuildContext context) async {
    final selected = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return _MonthSelectorSheet(selectedMonth: selectedMonth);
      },
    );

    if (selected != null) {
      onMonthChanged(selected);
    }
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Divider(height: 1, color: context.appColors.border);
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.items,
    required this.onShowAllTransactions,
  });

  final List<DashboardCategorySummary> items;
  final VoidCallback onShowAllTransactions;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (items.isEmpty) {
      return const _CompactEmptySection(
        title: 'Gastos por categoria',
        icon: Icons.donut_large,
        message: 'As despesas categorizadas aparecerão aqui.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Gastos por categoria',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: onShowAllTransactions,
              child: Text(
                'Ver todas',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 132,
              height: 132,
              child: _CategoryDonut(items: items),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: [
                  for (final item in items) _CategoryLegendRow(item: item),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({
    required this.accounts,
    required this.isBalanceVisible,
  });

  final List<DashboardAccountSummary> accounts;
  final bool isBalanceVisible;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (accounts.isEmpty) {
      return const _CompactEmptySection(
        title: 'Contas',
        icon: Icons.account_balance_wallet,
        message: 'Cadastre uma conta para acompanhar saldos.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Contas',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemBuilder: (context, index) {
              final account = accounts[index];

              return _AccountCard(
                account: account,
                isBalanceVisible: isBalanceVisible,
              );
            },
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemCount: accounts.length,
          ),
        ),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account, required this.isBalanceVisible});

  final DashboardAccountSummary account;
  final bool isBalanceVisible;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            _formatMoney(account.balanceCents, isBalanceVisible),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: colors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTransactionsSection extends StatelessWidget {
  const _RecentTransactionsSection({
    required this.transactions,
    required this.isBalanceVisible,
  });

  final List<DashboardTransactionSummary> transactions;
  final bool isBalanceVisible;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (transactions.isEmpty) {
      return const _CompactEmptySection(
        title: 'Últimas transações',
        icon: Icons.receipt_long,
        message: 'As transações recentes aparecerão aqui.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Últimas transações',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (final transaction in transactions)
                TransactionListItem(
                  description: transaction.description,
                  categoryName: transaction.categoryName,
                  amountCents: isBalanceVisible ? transaction.amountCents : 0,
                  type: transaction.type,
                  hiddenAmountLabel: isBalanceVisible ? null : '••••',
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthSelectorSheet extends StatelessWidget {
  const _MonthSelectorSheet({required this.selectedMonth});

  final DateTime selectedMonth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: 12,
        itemBuilder: (context, index) {
          final month = DateTime(selectedMonth.year, index + 1);
          final isSelected = month.month == selectedMonth.month;

          return ListTile(
            title: Text(_monthLabel(month)),
            trailing: isSelected ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context).pop(month),
          );
        },
      ),
    );
  }

  String _monthLabel(DateTime date) {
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

String _formatMoney(int cents, bool isVisible) {
  if (!isVisible) {
    return '••••';
  }

  return MoneyFormatter.brl(cents);
}

class _CompactEmptySection extends StatelessWidget {
  const _CompactEmptySection({
    required this.title,
    required this.icon,
    required this.message,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: EmptyState(
            icon: icon,
            title: 'Nada por enquanto',
            message: message,
          ),
        ),
      ],
    );
  }
}

class _CategoryLegendRow extends StatelessWidget {
  const _CategoryLegendRow({required this.item});

  final DashboardCategorySummary item;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: Color(item.colorValue),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 34,
            child: Text(
              '${item.percent}%',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            MoneyFormatter.brl(item.amountCents),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDonut extends StatelessWidget {
  const _CategoryDonut({required this.items});

  final List<DashboardCategorySummary> items;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CategoryDonutPainter(items));
  }
}

class _CategoryDonutPainter extends CustomPainter {
  const _CategoryDonutPainter(this.items);

  final List<DashboardCategorySummary> items;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final strokeWidth = size.width * 0.22;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    var start = -math.pi / 2;

    for (final item in items) {
      final sweep = item.fraction * math.pi * 2;
      paint.color = Color(item.colorValue);
      canvas.drawArc(rect.deflate(strokeWidth / 2), start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) {
    return oldDelegate.items != items;
  }
}
