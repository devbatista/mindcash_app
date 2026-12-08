import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/data/services/backup_file_service.dart';

void main() {
  test('builds backup file name with zero-padded date', () {
    expect(
      backupFileName(DateTime(2026, 3, 7, 22, 15), 'json'),
      'mindcash-backup-2026-03-07.json',
    );
    expect(
      backupFileName(DateTime(2026, 12, 25), 'csv'),
      'mindcash-backup-2026-12-25.csv',
    );
  });
}
