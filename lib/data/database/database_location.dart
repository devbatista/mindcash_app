import 'dart:io';

import 'package:path_provider/path_provider.dart';

const databaseFileName = 'mindcash.sqlite';

/// Caminho do banco usado pelo app.
///
/// Fica na pasta de suporte do app (Android: `files/`, iOS/macOS:
/// `Library/Application Support`), que não é limpa pelo sistema.
Future<String> resolveDatabasePath() async {
  final directory = await getApplicationSupportDirectory();
  if (!directory.existsSync()) {
    directory.createSync(recursive: true);
  }

  final path = '${directory.path}/$databaseFileName';
  final legacyPath = legacyDatabasePath();
  if (legacyPath != null) {
    await moveLegacyDatabase(legacyPath: legacyPath, newPath: path);
  }

  return path;
}

/// Local usado pelas versões antigas do app (só iOS/macOS):
/// `HOME/Library/Application Support/MindCash/mindcash.sqlite`.
String? legacyDatabasePath() {
  if (!Platform.isIOS && !Platform.isMacOS) {
    return null;
  }

  final environment = Platform.environment;
  final home = environment['HOME'] ?? environment['CFFIXED_USER_HOME'];
  if (home == null || home.isEmpty) {
    return null;
  }

  return '$home/Library/Application Support/MindCash/$databaseFileName';
}

/// Move o banco antigo (e arquivos auxiliares do SQLite) para o novo caminho
/// quando o antigo existe e o novo ainda não. Retorna true se moveu.
Future<bool> moveLegacyDatabase({
  required String legacyPath,
  required String newPath,
}) async {
  if (legacyPath == newPath) {
    return false;
  }

  final legacyFile = File(legacyPath);
  if (!legacyFile.existsSync() || File(newPath).existsSync()) {
    return false;
  }

  File(newPath).parent.createSync(recursive: true);

  // Os auxiliares vão primeiro: se algo falhar no meio, o arquivo principal
  // continua no lugar antigo e a migração é tentada de novo na próxima vez.
  for (final suffix in const ['-wal', '-shm', '-journal']) {
    final auxiliary = File('$legacyPath$suffix');
    if (auxiliary.existsSync()) {
      await _moveFile(auxiliary, '$newPath$suffix');
    }
  }
  await _moveFile(legacyFile, newPath);

  return true;
}

Future<void> _moveFile(File source, String targetPath) async {
  try {
    await source.rename(targetPath);
  } on FileSystemException {
    // rename falha entre volumes diferentes: copia e só depois apaga.
    await source.copy(targetPath);
    await source.delete();
  }
}
