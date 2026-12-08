import 'package:flutter/widgets.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/services/backup_file_service.dart';

class AppDependencies extends InheritedWidget {
  const AppDependencies({
    required this.database,
    required super.child,
    this.backupFiles = const BackupFileService(),
    super.key,
  });

  final AppDatabase database;
  final BackupFileService backupFiles;

  static AppDatabase databaseOf(BuildContext context) {
    final dependencies = context
        .dependOnInheritedWidgetOfExactType<AppDependencies>();

    assert(
      dependencies != null,
      'AppDependencies was not found above this context.',
    );

    return dependencies!.database;
  }

  static BackupFileService backupFilesOf(BuildContext context) {
    final dependencies = context
        .dependOnInheritedWidgetOfExactType<AppDependencies>();

    assert(
      dependencies != null,
      'AppDependencies was not found above this context.',
    );

    return dependencies!.backupFiles;
  }

  @override
  bool updateShouldNotify(AppDependencies oldWidget) {
    return oldWidget.database != database ||
        oldWidget.backupFiles != backupFiles;
  }
}
