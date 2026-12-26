import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// The password of the admin panel, kept only as a salted and stretched hash
/// (PBKDF2 with HMAC-SHA256). It keeps players out of the panel; it cannot
/// stop someone who builds the app from its source.
class AdminGate {
  const AdminGate({
    this.salt = 'c0a8f3e1b7d24596',
    this.hash = 'nWI0dASNMYjkaz0/+edSmXiQ8Ew9UwBPDUSzAz/iSBM=',
    this.rounds = 20000,
  });

  final String salt;
  final String hash;
  final int rounds;

  bool opens(String password) =>
      hashOf(password, salt: salt, rounds: rounds) == hash;

  static String hashOf(
    String password, {
    required String salt,
    required int rounds,
  }) {
    final mac = Hmac(sha256, utf8.encode(password));
    var link = mac.convert([...utf8.encode(salt), 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(link);
    for (var round = 1; round < rounds; round++) {
      link = mac.convert(link).bytes;
      for (var i = 0; i < result.length; i++) {
        result[i] ^= link[i];
      }
    }
    return base64.encode(result);
  }
}
