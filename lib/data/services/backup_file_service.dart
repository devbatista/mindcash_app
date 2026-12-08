import 'dart:convert';
import 'dart:ui';

import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';

/// Lê e compartilha arquivos de backup pelos menus nativos do sistema.
///
/// Fica separado do LocalBackupService (que só gera e lê texto) para que
/// as telas possam ser testadas com uma versão falsa.
class BackupFileService {
  const BackupFileService();

  /// Abre o menu de compartilhar com o [content] como arquivo [fileName].
  /// [origin] é a área do botão na tela, exigida pelo iPad.
  Future<void> shareFile({
    required String fileName,
    required String content,
    required String mimeType,
    Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(utf8.encode(content), mimeType: mimeType)],
        fileNameOverrides: [fileName],
        sharePositionOrigin: origin,
      ),
    );
  }

  /// Abre o seletor de arquivos e devolve o conteúdo do JSON escolhido, ou
  /// null se o usuário cancelar.
  Future<String?> pickJsonFile() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Backup JSON',
          extensions: ['json'],
          // Arquivos recebidos por apps de mensagem às vezes chegam como
          // text/plain ou octet-stream; o conteúdo é validado depois.
          mimeTypes: [
            'application/json',
            'text/plain',
            'application/octet-stream',
          ],
          uniformTypeIdentifiers: ['public.json'],
        ),
      ],
    );

    return file?.readAsString();
  }
}

/// Nome do arquivo de backup com a data: mindcash-backup-2026-12-08.json
String backupFileName(DateTime date, String extension) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return 'mindcash-backup-${date.year}-$month-$day.$extension';
}
