import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/core/utils/date_utils.dart';

void main() {
  test('clamps day to the last day of the month', () {
    expect(dateWithClampedDay(DateTime(2025, 2), 31), DateTime(2025, 2, 28));
    expect(dateWithClampedDay(DateTime(2024, 2), 31), DateTime(2024, 2, 29));
    expect(dateWithClampedDay(DateTime(2025, 4), 31), DateTime(2025, 4, 30));
    expect(dateWithClampedDay(DateTime(2025, 12), 15), DateTime(2025, 12, 15));
  });
}
