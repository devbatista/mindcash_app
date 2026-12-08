import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/data/database/database_location.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('mindcash_location_test');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  test('moves legacy database and sqlite side files to the new path', () async {
    final legacyPath = '${root.path}/legacy/MindCash/mindcash.sqlite';
    final newPath = '${root.path}/support/mindcash.sqlite';
    File(legacyPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('dados');
    File('$legacyPath-wal').writeAsStringSync('wal');

    final moved = await moveLegacyDatabase(
      legacyPath: legacyPath,
      newPath: newPath,
    );

    expect(moved, isTrue);
    expect(File(newPath).readAsStringSync(), 'dados');
    expect(File('$newPath-wal').readAsStringSync(), 'wal');
    expect(File(legacyPath).existsSync(), isFalse);
    expect(File('$legacyPath-wal').existsSync(), isFalse);
  });

  test('keeps new database when both files exist', () async {
    final legacyPath = '${root.path}/legacy/mindcash.sqlite';
    final newPath = '${root.path}/support/mindcash.sqlite';
    File(legacyPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('antigo');
    File(newPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('novo');

    final moved = await moveLegacyDatabase(
      legacyPath: legacyPath,
      newPath: newPath,
    );

    expect(moved, isFalse);
    expect(File(newPath).readAsStringSync(), 'novo');
    expect(File(legacyPath).existsSync(), isTrue);
  });

  test('does nothing when there is no legacy database', () async {
    final newPath = '${root.path}/support/mindcash.sqlite';

    final moved = await moveLegacyDatabase(
      legacyPath: '${root.path}/missing.sqlite',
      newPath: newPath,
    );

    expect(moved, isFalse);
    expect(File(newPath).existsSync(), isFalse);
  });
}
