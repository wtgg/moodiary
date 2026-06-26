import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:moodiary/src/rust/api/aes.dart';
import 'package:moodiary/utils/web_crypto.dart';

class AesUtil {
  /// 生成密钥
  /// - IO: 走 Rust 端 ring::pbkdf2(PBKDF2-HMAC-SHA256, 100k, 32B)
  /// - Web: 走 dart cryptography 包 WebCrypto 后端(P2.2 字节对齐 Rust)
  static Future<Uint8List> deriveKey({
    required String salt,
    required String userKey,
  }) async {
    if (kIsWeb) {
      return await WebCrypto.deriveKey(salt: salt, userKey: userKey);
    }
    return await AesEncryption.deriveKey(salt: salt, userKey: userKey);
  }

  /// 加密数据
  /// - IO: Rust ring::aead::AES_256_GCM
  /// - Web: dart cryptography 包 AesGcm.with256bits()(P2.2 字节对齐)
  static Future<Uint8List> encrypt({
    required Uint8List key,
    required String data,
  }) async {
    final keyBytes = key;
    final dataBytes = utf8.encode(data);
    if (kIsWeb) {
      return await WebCrypto.encrypt(key: keyBytes, data: dataBytes);
    }
    final encrypted = await AesEncryption.encrypt(
      key: keyBytes,
      data: dataBytes,
    );
    return encrypted;
  }

  /// 解密数据
  /// - IO: Rust ring::aead  open_in_place
  /// - Web: dart cryptography 包 SecretBox + decrypt(P2.2 字节对齐)
  static Future<String> decrypt({
    required Uint8List key,
    required Uint8List encryptedData,
  }) async {
    final keyBytes = key;
    final encryptedBytes = encryptedData;
    if (kIsWeb) {
      final decrypted = await WebCrypto.decrypt(
        key: keyBytes,
        encryptedData: encryptedBytes,
      );
      return utf8.decode(decrypted);
    }
    final decrypted = await AesEncryption.decrypt(
      key: keyBytes,
      encryptedData: encryptedBytes,
    );
    return utf8.decode(decrypted);
  }

  /// 基于时间窗口加密
  static Future<Uint8List> encryptWithTimeWindow({
    required String data,
    required Duration validDuration,
  }) async {
    final timeSlot = _currentTimeSlot(validDuration);
    final dynamicKey = md5.convert(utf8.encode(timeSlot.toString())).toString();
    final salt = _dailySalt();

    final aesKey = await deriveKey(salt: salt, userKey: dynamicKey);
    return await encrypt(key: aesKey, data: data);
  }

  /// 基于时间窗口解密
  static Future<String?> decryptWithTimeWindow({
    required Uint8List encryptedData,
    required Duration validDuration,
    int toleranceSlots = 1,
  }) async {
    final currentSlot = _currentTimeSlot(validDuration);
    final salt = _dailySalt();

    for (int offset = 0; offset <= toleranceSlots; offset++) {
      for (final slot in [currentSlot - offset, currentSlot + offset]) {
        final dynamicKey = md5.convert(utf8.encode(slot.toString())).toString();
        final aesKey = await deriveKey(salt: salt, userKey: dynamicKey);
        try {
          final result = await decrypt(
            key: aesKey,
            encryptedData: encryptedData,
          );
          return result;
        } catch (_) {
          continue;
        }
      }
    }

    return null;
  }

  static int _currentTimeSlot(Duration duration) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return now ~/ duration.inMilliseconds;
  }

  static String _dailySalt() {
    final date = DateTime.now();
    return md5
        .convert(utf8.encode('${date.year}-${date.month}-${date.day}'))
        .toString();
  }
}
