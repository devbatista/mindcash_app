/// Data no [day] do mês de [month], limitada ao último dia do mês.
///
/// Ex.: dia 31 em fevereiro/2025 vira 28/02/2025, e não 03/03/2025.
DateTime dateWithClampedDay(DateTime month, int day) {
  final lastDay = DateTime(month.year, month.month + 1, 0).day;

  return DateTime(month.year, month.month, day.clamp(1, lastDay));
}
