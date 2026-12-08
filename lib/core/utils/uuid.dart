import 'dart:math';

final _random = Random.secure();

/// Gera um UUID v4 (aleatório, RFC 4122), ex.:
/// `3f2b8c1e-9a4d-4c7b-b1e2-7d9f0a6c5e43`.
///
/// Usado como identificador estável dos registros para a sincronização
/// futura. Registros antigos mantêm o uuid que já tinham.
String generateUuid() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // versão 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variante RFC 4122

  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();

  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
