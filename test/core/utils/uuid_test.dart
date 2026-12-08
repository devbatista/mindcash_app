import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/core/utils/uuid.dart';

void main() {
  test('generates valid and unique UUID v4 values', () {
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final values = List.generate(1000, (_) => generateUuid());

    expect(values.every(pattern.hasMatch), isTrue);
    expect(values.toSet(), hasLength(values.length));
  });
}
