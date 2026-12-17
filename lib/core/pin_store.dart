import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mã PIN của bố mẹ và mã khôi phục. Chỉ lưu bản băm, không lưu mã gốc.
class PinStore {
  PinStore(this._prefs, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final SharedPreferences _prefs;
  final DateTime Function() _now;

  static const pinLength = 4;
  static const _freeAttempts = 5;
  static const _rounds = 10000;

  // Bỏ các ký tự dễ nhìn nhầm: 0/O, 1/I/L.
  static const _recoveryAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  bool get hasPin => _prefs.containsKey('pin');

  Future<void> setPin(String pin) async {
    await _prefs.setString('pin', _seal(pin));
    await _clearFailures();
  }

  /// Thời gian còn phải chờ sau khi nhập sai nhiều lần.
  Duration get lockedFor {
    final until = DateTime.fromMillisecondsSinceEpoch(_prefs.getInt('pinLockedUntil') ?? 0);
    final left = until.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  Future<bool> checkPin(String pin) => _check('pin', pin);

  /// Tạo mã khôi phục mới. Mã chỉ hiện đúng một lần này.
  Future<String> createRecoveryCode() async {
    final random = Random.secure();
    final code = List.generate(
      8,
      (_) => _recoveryAlphabet[random.nextInt(_recoveryAlphabet.length)],
    ).join();
    await _prefs.setString('recovery', _seal(code));
    return '${code.substring(0, 4)}-${code.substring(4)}';
  }

  Future<bool> checkRecoveryCode(String code) =>
      _check('recovery', code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), ''));

  Future<bool> _check(String key, String secret) async {
    final sealed = _prefs.getString(key);
    if (sealed == null || lockedFor > Duration.zero) return false;
    final salt = sealed.split(':').first;
    if (_hash(secret, base64Decode(salt)) == sealed) {
      await _clearFailures();
      return true;
    }
    final failures = (_prefs.getInt('pinFailures') ?? 0) + 1;
    await _prefs.setInt('pinFailures', failures);
    if (failures >= _freeAttempts) {
      // Sai từ lần thứ năm: chờ 1, 2, 4... phút, tối đa 1 giờ.
      final minutes = min(60, 1 << min(6, failures - _freeAttempts));
      await _prefs.setInt(
        'pinLockedUntil',
        _now().add(Duration(minutes: minutes)).millisecondsSinceEpoch,
      );
    }
    return false;
  }

  Future<void> _clearFailures() async {
    await _prefs.remove('pinFailures');
    await _prefs.remove('pinLockedUntil');
  }

  static String _seal(String secret) {
    final random = Random.secure();
    return _hash(secret, Uint8List.fromList(List.generate(16, (_) => random.nextInt(256))));
  }

  /// PBKDF2-HMAC-SHA256, một khối.
  static String _hash(String secret, Uint8List salt) {
    final hmac = Hmac(sha256, utf8.encode(secret));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final output = Uint8List.fromList(block);
    for (var round = 1; round < _rounds; round++) {
      block = hmac.convert(block).bytes;
      for (var i = 0; i < output.length; i++) {
        output[i] ^= block[i];
      }
    }
    return '${base64Encode(salt)}:${base64Encode(output)}';
  }
}
