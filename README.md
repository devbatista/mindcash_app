# MindCash

App de finanças pessoais em Flutter que funciona sem internet. Os dados ficam no aparelho.

## Funcionalidades

- Contas, categorias e lançamentos
- Cartões de crédito, faturas e parcelamentos
- Lançamentos recorrentes
- Painel com resumo do mês e relatórios
- Bloqueio do app por biometria
- Backup local

## Stack

- Flutter
- Drift (SQLite) como banco local
- `local_auth` para biometria

O código está separado em `data` (banco e repositórios), `domain` (modelos e serviços) e `presentation` (telas e widgets).

## Rodando

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```
