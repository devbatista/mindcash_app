import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcash_app/data/database/app_database.dart';
import 'package:mindcash_app/data/repositories/account_repository.dart';
import 'package:mindcash_app/data/repositories/app_settings_repository.dart';
import 'package:mindcash_app/data/repositories/category_repository.dart';
import 'package:mindcash_app/data/repositories/credit_card_repository.dart';
import 'package:mindcash_app/data/repositories/recurrence_repository.dart';
import 'package:mindcash_app/data/repositories/transaction_repository.dart';
import 'package:mindcash_app/data/services/backup_file_service.dart';
import 'package:mindcash_app/data/services/local_backup_service.dart';
import 'package:mindcash_app/presentation/app/mindcash_app.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.memory();
    await AppSettingsRepository(
      database,
    ).completeOnboarding(userName: 'DevBatista', currencyCode: 'BRL');
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> pumpMindCashApp(
    WidgetTester tester, {
    AppDatabase? appDatabase,
    BackupFileService backupFiles = const BackupFileService(),
  }) async {
    await tester.pumpWidget(
      MindCashApp(database: appDatabase ?? database, backupFiles: backupFiles),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openNewTransaction(
    WidgetTester tester, {
    String type = 'Despesa',
  }) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Novo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(type));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the MindCash app shell', (tester) async {
    await pumpMindCashApp(tester);

    expect(find.text('Olá, DevBatista'), findsOneWidget);
    expect(find.text('Saldo total'), findsOneWidget);
    expect(find.text('R\$ 0,00'), findsWidgets);
    expect(find.text('Novo'), findsOneWidget);
  });

  testWidgets('greets without a name when user name is empty', (tester) async {
    await AppSettingsRepository(
      database,
    ).completeOnboarding(userName: '', currencyCode: 'BRL');

    await pumpMindCashApp(tester);

    expect(find.text('Olá!'), findsOneWidget);
    expect(find.textContaining('DevBatista'), findsNothing);
  });

  testWidgets('completes initial onboarding', (tester) async {
    await LocalBackupService(database).resetAllData();

    await pumpMindCashApp(tester);

    expect(find.text('MindCash'), findsOneWidget);
    expect(find.text('Nome do usuário'), findsOneWidget);
    expect(find.text('Conta inicial'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Rafael');
    await tester.enterText(find.byType(TextFormField).at(1), 'Banco');
    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Saldo inicial'),
      '4500',
    );
    await tester.ensureVisible(find.text('Começar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    final settings = await AppSettingsRepository(database).getSettings();
    final accounts = await AccountRepository(database).listActiveAccounts();
    final categories = await CategoryRepository(
      database,
    ).listActiveCategories();

    expect(settings.hasCompletedOnboarding, isTrue);
    expect(settings.userName, 'Rafael');
    expect(accounts, hasLength(1));
    expect(accounts.single.name, 'Banco');
    expect(accounts.single.initialBalanceCents, 4500);
    expect(categories, isNotEmpty);
  });

  testWidgets('navigates between main sections', (tester) async {
    await pumpMindCashApp(tester);

    await tester.tap(find.text('Transações'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhuma transação encontrada'), findsOneWidget);
  });

  testWidgets('opens new transaction route from create menu', (tester) async {
    await AccountRepository(
      database,
    ).createAccount(name: 'Carteira', type: 'wallet');
    await CategoryRepository(
      database,
    ).createCategory(name: 'Mercado', type: 'expense');

    await pumpMindCashApp(tester);

    await openNewTransaction(tester);

    expect(find.text('Nova transação'), findsWidgets);
    expect(find.text('Valor'), findsOneWidget);
    expect(find.text('Descrição'), findsOneWidget);
  });

  testWidgets('creates transaction from new transaction form', (tester) async {
    await AccountRepository(
      database,
    ).createAccount(name: 'Carteira', type: 'wallet');
    await CategoryRepository(
      database,
    ).createCategory(name: 'Mercado', type: 'expense');

    await pumpMindCashApp(tester);

    await openNewTransaction(tester);

    await tester.enterText(find.byType(TextFormField).at(0), '12345');
    await tester.enterText(find.byType(TextFormField).at(1), 'Compra do mês');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final transactions = await TransactionRepository(
      database,
    ).listActiveTransactions();

    expect(transactions, hasLength(1));
    expect(transactions.single.description, 'Compra do mês');
    expect(transactions.single.amountCents, 12345);
    expect(find.text('Saldo total'), findsOneWidget);
  });

  testWidgets('creates credit card expense from new transaction form', (
    tester,
  ) async {
    await AccountRepository(
      database,
    ).createAccount(name: 'Carteira', type: 'wallet');
    await CategoryRepository(
      database,
    ).createCategory(name: 'Mercado', type: 'expense');
    final card = await CreditCardRepository(database).createCreditCard(
      name: 'Nubank',
      limitCents: 500000,
      closingDay: 10,
      dueDay: 17,
    );

    await pumpMindCashApp(tester);

    await openNewTransaction(tester);

    await tester.tap(find.text('Cartão'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '4590');
    await tester.enterText(find.byType(TextFormField).at(1), 'Livro');
    await tester.scrollUntilVisible(
      find.text('Salvar'),
      200,
      scrollable: find
          .descendant(of: find.byType(Form), matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final transactions = await TransactionRepository(
      database,
    ).listActiveTransactions();

    expect(transactions, hasLength(1));
    expect(transactions.single.creditCardId, card.id);
    expect(transactions.single.sourceAccountId, isNull);
  });

  testWidgets('transfer form never keeps destination equal to source', (
    tester,
  ) async {
    final bank = await AccountRepository(
      database,
    ).createAccount(name: 'Banco', type: 'checking');
    final wallet = await AccountRepository(
      database,
    ).createAccount(name: 'Carteira', type: 'wallet');

    await pumpMindCashApp(tester);
    await openNewTransaction(tester, type: 'Transferência');

    // Origem padrão: Banco; destino padrão: Carteira. Troca a origem para
    // Carteira e o destino precisa passar a ser Banco.
    await tester.tap(find.byKey(const ValueKey('account-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carteira').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '5000');
    await tester.enterText(find.byType(TextFormField).at(1), 'Saque');
    await tester.scrollUntilVisible(
      find.text('Salvar'),
      200,
      scrollable: find
          .descendant(of: find.byType(Form), matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final transfer = (await TransactionRepository(
      database,
    ).listTransactions(type: 'transfer')).single;

    expect(transfer.sourceAccountId, wallet.id);
    expect(transfer.destinationAccountId, bank.id);
  });

  testWidgets('toggles dashboard amount visibility', (tester) async {
    await pumpMindCashApp(tester);

    await tester.tap(find.byTooltip('Ocultar valores'));
    await tester.pump();

    expect(find.byTooltip('Mostrar valores'), findsOneWidget);
    expect(find.text('••••'), findsWidgets);
  });

  testWidgets('changes dashboard month from selector', (tester) async {
    await pumpMindCashApp(tester);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pumpAndSettle();

    final year = DateTime.now().year;
    await tester.tap(find.text('Janeiro/$year'));
    await tester.pumpAndSettle();

    expect(find.text('Janeiro/$year'), findsOneWidget);
  });

  testWidgets('opens transactions tab from dashboard category action', (
    tester,
  ) async {
    final accountRepository = AccountRepository(database);
    final categoryRepository = CategoryRepository(database);
    final transactionRepository = TransactionRepository(database);
    final account = await accountRepository.createAccount(
      name: 'Carteira',
      type: 'wallet',
    );
    final category = await categoryRepository.createCategory(
      name: 'Mercado',
      type: 'expense',
    );
    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 1000,
      description: 'Compra',
      date: DateTime.now(),
      sourceAccountId: account.id,
      categoryId: category.id,
    );

    await pumpMindCashApp(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver todas'));
    await tester.pumpAndSettle();

    expect(find.text('Transações'), findsWidgets);
    expect(find.text('Compra'), findsOneWidget);
  });

  testWidgets('filters and searches transactions', (tester) async {
    final accountRepository = AccountRepository(database);
    final transactionRepository = TransactionRepository(database);
    final account = await accountRepository.createAccount(
      name: 'Carteira',
      type: 'wallet',
    );
    await transactionRepository.createTransaction(
      type: 'expense',
      amountCents: 1000,
      description: 'Mercado',
      date: DateTime.now(),
      sourceAccountId: account.id,
    );
    await transactionRepository.createTransaction(
      type: 'income',
      amountCents: 2000,
      description: 'Salário',
      date: DateTime.now(),
      sourceAccountId: account.id,
    );

    await pumpMindCashApp(tester);

    await tester.tap(find.text('Transações'));
    await tester.pumpAndSettle();

    expect(find.text('Mercado'), findsOneWidget);
    expect(find.text('Salário'), findsOneWidget);

    await tester.tap(find.text('Despesas'));
    await tester.pumpAndSettle();

    expect(find.text('Mercado'), findsOneWidget);
    expect(find.text('Salário'), findsNothing);

    await tester.enterText(find.byType(TextField), 'mer');
    await tester.pumpAndSettle();

    expect(find.text('Mercado'), findsOneWidget);
  });

  testWidgets('creates account from accounts screen', (tester) async {
    await pumpMindCashApp(tester);

    await tester.tap(find.text('Contas').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Banco');
    await tester.enterText(find.byType(TextFormField).at(1), '15000');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Banco'), findsOneWidget);
    expect(find.text('R\$ 150,00'), findsOneWidget);
  });

  testWidgets('does not deactivate account with transactions', (tester) async {
    final account = await AccountRepository(
      database,
    ).createAccount(name: 'Carteira', type: 'wallet');
    await TransactionRepository(database).createTransaction(
      type: 'income',
      amountCents: 1000,
      description: 'Entrada',
      date: DateTime.now(),
      sourceAccountId: account.id,
    );

    await pumpMindCashApp(tester);

    await tester.tap(find.text('Contas').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inativar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Conta com transações não pode ser inativada.'),
      findsOneWidget,
    );
  });

  testWidgets('creates credit card from cards screen', (tester) async {
    await pumpMindCashApp(tester);

    await tester.tap(find.text('Cartões').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Criar cartão'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Nubank');
    await tester.enterText(find.byType(TextFormField).at(1), '500000');
    await tester.enterText(find.byType(TextFormField).at(2), '10');
    await tester.enterText(find.byType(TextFormField).at(3), '17');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final cards = await CreditCardRepository(database).listActiveCreditCards();

    expect(cards, hasLength(1));
    expect(cards.single.name, 'Nubank');
    expect(find.text('Nubank'), findsOneWidget);
    expect(find.text('Limite R\$ 5.000,00'), findsOneWidget);
  });

  testWidgets('pays credit card invoice choosing the account', (tester) async {
    final account = await AccountRepository(database).createAccount(
      name: 'Banco',
      type: 'checking',
      initialBalanceCents: 100000,
    );
    final card = await CreditCardRepository(database).createCreditCard(
      name: 'Nubank',
      limitCents: 500000,
      closingDay: 31,
      dueDay: 10,
    );
    await TransactionRepository(database).createTransaction(
      type: 'expense',
      amountCents: 25000,
      description: 'Mercado',
      date: DateTime.now(),
      creditCardId: card.id,
    );

    await pumpMindCashApp(tester);

    await tester.tap(find.text('Cartões').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nubank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar pagamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banco'));
    await tester.pumpAndSettle();

    final transactionRepository = TransactionRepository(database);
    final payment = (await transactionRepository.listTransactions(
      type: 'invoice_payment',
    )).single;
    // Agregações do Drift precisam do relógio real fora do pump.
    final balance = await tester.runAsync(
      () => transactionRepository.calculateAccountBalance(account.id),
    );

    expect(payment.amountCents, 25000);
    expect(payment.sourceAccountId, account.id);
    expect(balance, 75000);
  });

  testWidgets('creates recurrence from more screen', (tester) async {
    await AccountRepository(
      database,
    ).createAccount(name: 'Carteira', type: 'wallet');
    await CategoryRepository(
      database,
    ).createCategory(name: 'Assinaturas', type: 'expense');

    await pumpMindCashApp(tester);

    await tester.tap(find.text('Mais').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Recorrências'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Criar recorrência'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '3990');
    await tester.enterText(find.byType(TextFormField).at(1), 'Streaming');
    await tester.enterText(find.byType(TextFormField).at(2), '15');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final recurrences = await RecurrenceRepository(
      database,
    ).listActiveRecurrences();

    expect(recurrences, hasLength(1));
    expect(recurrences.single.description, 'Streaming');
    expect(find.text('Streaming'), findsOneWidget);
  });

  testWidgets('shows settings tab without staying on loading', (tester) async {
    await CategoryRepository(
      database,
    ).createCategory(name: 'Mercado', type: 'expense');

    await pumpMindCashApp(tester);

    await tester.tap(find.text('Mais').last);
    await tester.pumpAndSettle();

    expect(find.text('Preferências'), findsOneWidget);
    expect(find.text('Nome do usuário'), findsOneWidget);
    expect(find.text('Moeda padrão'), findsOneWidget);
    expect(find.text('Bloqueio por biometria'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Categorias'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(find.text('Dados locais'), findsOneWidget);
    expect(find.text('Sobre o app'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('shows reports tab with monthly summary', (tester) async {
    final account = await AccountRepository(
      database,
    ).createAccount(name: 'Carteira', type: 'wallet');
    final category = await CategoryRepository(
      database,
    ).createCategory(name: 'Mercado', type: 'expense');
    await TransactionRepository(database).createTransaction(
      type: 'expense',
      amountCents: 2500,
      description: 'Compra',
      date: DateTime.now(),
      sourceAccountId: account.id,
      categoryId: category.id,
    );

    await pumpMindCashApp(tester);

    await tester.tap(find.text('Mais').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Relatórios'));
    await tester.pumpAndSettle();

    expect(find.text('Resumo mensal'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(find.text('Gastos por categoria'), findsOneWidget);
    expect(find.text('Mercado'), findsOneWidget);
  });

  Future<void> openBackupTab(WidgetTester tester) async {
    await tester.tap(find.text('Mais').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Backup'));
    await tester.pumpAndSettle();
  }

  testWidgets('imports backup from file and offers safety backup', (
    tester,
  ) async {
    await AccountRepository(
      database,
    ).createAccount(name: 'Conta do arquivo', type: 'checking');
    final backup = await tester.runAsync(
      () => LocalBackupService(database).exportJson(),
    );
    await AccountRepository(
      database,
    ).createAccount(name: 'Conta atual', type: 'wallet');
    final files = _FakeBackupFileService(pickedJson: backup);

    await pumpMindCashApp(tester, backupFiles: files);
    await openBackupTab(tester);

    await tester.ensureVisible(find.text('Escolher arquivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escolher arquivo'));
    await tester.pumpAndSettle();
    expect(find.text('Backup válido.'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Importar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Importar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Importar').last);
    await tester.pumpAndSettle();

    final accounts = await AccountRepository(database).listActiveAccounts();
    expect(accounts.map((account) => account.name), ['Conta do arquivo']);

    await tester.scrollUntilVisible(
      find.text('Backup de segurança'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Exportar').last);
    await tester.pumpAndSettle();

    expect(files.shared.single.content, contains('Conta atual'));
    expect(files.shared.single.fileName, endsWith('.json'));
  });

  testWidgets('rejects invalid backup file', (tester) async {
    final files = _FakeBackupFileService(pickedJson: '{"data":{}}');
    await pumpMindCashApp(tester, backupFiles: files);
    await openBackupTab(tester);

    await tester.ensureVisible(find.text('Escolher arquivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escolher arquivo'));
    await tester.pumpAndSettle();

    expect(find.text('Versão de backup não suportada.'), findsOneWidget);
    final importButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Importar'),
    );
    expect(importButton.onPressed, isNull);
  });

  testWidgets('exports JSON and CSV backups as files', (tester) async {
    final files = _FakeBackupFileService();
    await pumpMindCashApp(tester, backupFiles: files);
    await openBackupTab(tester);

    expect(find.text('Exportar JSON'), findsOneWidget);
    expect(find.text('Importar JSON'), findsOneWidget);

    await tester.tap(find.text('Exportar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar').at(1));
    await tester.pumpAndSettle();

    expect(files.shared, hasLength(2));
    expect(
      files.shared[0].fileName,
      matches(r'^mindcash-backup-\d{4}-\d{2}-\d{2}\.json$'),
    );
    expect(files.shared[0].mimeType, 'application/json');
    expect(files.shared[0].content, contains('backupVersion'));
    expect(files.shared[1].fileName, endsWith('.csv'));
    expect(files.shared[1].content, contains('"descricao"'));
  });
}

class _SharedFile {
  const _SharedFile(this.fileName, this.content, this.mimeType);

  final String fileName;
  final String content;
  final String mimeType;
}

class _FakeBackupFileService implements BackupFileService {
  _FakeBackupFileService({this.pickedJson});

  final String? pickedJson;
  final shared = <_SharedFile>[];

  @override
  Future<void> shareFile({
    required String fileName,
    required String content,
    required String mimeType,
    Rect? origin,
  }) async {
    shared.add(_SharedFile(fileName, content, mimeType));
  }

  @override
  Future<String?> pickJsonFile() async => pickedJson;
}
