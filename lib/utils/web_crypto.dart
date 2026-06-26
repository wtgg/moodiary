/// Web 端 AES-256-GCM + PBKDF2 实现 (P2)
///
/// 字节对齐 Android 端 Rust 实现 (lib/src/rust/api/aes.rs):
/// - KDF: PBKDF2-HMAC-SHA256, 100_000 迭代, 32 字节输出
/// - AEAD: AES-256-GCM, 12 字节随机 nonce, 16 字节 MAC
/// - 输出格式: [nonce(12) ‖ ciphertext ‖ mac(16)]
/// - AAD: 空
///
/// 与 Rust 端不同:
/// - Web 端在浏览器跑, 不能用 ring::pbkdf2 + ring::aead
/// - 用 `package:cryptography` 2.7.0 (Pbkdf2 + AesGcm + SecretKey + Mac)
///   在浏览器走 WebCrypto SubtleCrypto 后端, 在 VM 测试走纯 Dart 实现
/// - WebCrypto 在浏览器上随机数走 crypto.getRandomValues (CSPRNG),
///   与 ring::SystemRandom 字节等价
///
/// 业务调用入口在 lib/utils/aes_util.dart 的 AesUtil 静态方法,
/// 该文件用 kIsWeb 分支决定走 Rust 还是本类.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class WebCrypto {
  /// PBKDF2 迭代次数,与 Android 端 Rust ring::pbkdf2 一致.
  static const int _pbkdf2Iterations = 100000;

  /// 派生密钥长度 32 字节 (256-bit) = AES-256.
  static const int _keyLengthBytes = 32;

  /// AES-GCM nonce 长度 12 字节 (96-bit),GCM 标准.
  static const int _nonceLengthBytes = 12;

  /// AES-GCM MAC 长度 16 字节 (128-bit),GCM 标准.
  static const int _macLengthBytes = 16;

  /// 派生 32 字节 AES 密钥.
  ///
  /// 字节对齐 Android 端:
  /// ```rust
  /// pbkdf2::derive(
  ///     pbkdf2::PBKDF2_HMAC_SHA256,
  ///     NonZeroU32::new(100_000).unwrap(),
  ///     salt.as_bytes(),        // utf8(salt)
  ///     user_key.as_bytes(),    // utf8(userKey)
  ///     &mut result,             // 32 bytes
  /// )
  /// ```
  static Future<Uint8List> deriveKey({
    required String salt,
    required String userKey,
  }) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _pbkdf2Iterations,
      bits: _keyLengthBytes * 8,
    );
    final secretKey = SecretKey(utf8.encode(userKey));
    final saltBytes = utf8.encode(salt);
    final newKey = await pbkdf2.deriveKey(
      secretKey: secretKey,
      nonce: saltBytes,
    );
    return Uint8List.fromList(await newKey.extractBytes());
  }

  /// AES-256-GCM 加密.
  ///
  /// 输入: 明文字节 + 32 字节密钥.
  /// 输出: [nonce(12) ‖ ciphertext(N) ‖ mac(16)] 与 Android 端格式一致.
  ///
  /// 字节对齐 Android 端:
  /// ```rust
  /// let mut nonce_bytes = [0u8; 12];
  /// rng.fill(&mut nonce_bytes)?;        // 随机 nonce
  /// let nonce = Nonce::assume_unique_for_key(nonce_bytes);
  /// data.reserve(16);
  /// key.seal_in_place_append_tag(nonce, Aad::empty(), &mut data)?;
  /// // data = ciphertext(N) + tag(16)
  /// // encrypted_data = nonce(12) + data
  /// ```
  static Future<Uint8List> encrypt({
    required Uint8List key,
    required Uint8List data,
  }) async {
    assert(key.length == _keyLengthBytes, '密钥必须 32 字节 (AES-256)');
    final aes = AesGcm.with256bits();
    final secretKey = SecretKey(key);
    // 1) 生成 12 字节随机 nonce (CSPRNG)
    final nonce = _randomBytes(_nonceLengthBytes);
    // 2) 加密,AAD = 空
    final box = await aes.encrypt(data, secretKey: secretKey, nonce: nonce);
    // 3) box.cipherText + box.mac; box.cipherText 已含原始明文长度
    final ciphertext = box.cipherText;
    final mac = box.mac.bytes;
    assert(mac.length == _macLengthBytes, 'MAC 必须 16 字节');
    // 4) 输出: [nonce ‖ ciphertext ‖ mac]
    final out = Uint8List(
      _nonceLengthBytes + ciphertext.length + _macLengthBytes,
    );
    out.setRange(0, _nonceLengthBytes, nonce);
    out.setRange(
      _nonceLengthBytes,
      _nonceLengthBytes + ciphertext.length,
      ciphertext,
    );
    out.setRange(_nonceLengthBytes + ciphertext.length, out.length, mac);
    return out;
  }

  /// AES-256-GCM 解密.
  ///
  /// 输入: [nonce(12) ‖ ciphertext ‖ mac(16)] + 32 字节密钥.
  /// 输出: 明文字节.
  ///
  /// 字节对齐 Android 端:
  /// ```rust
  /// let (nonce_bytes, ciphertext_with_tag) = encrypted_data.split_at(12);
  /// let nonce = Nonce::try_assume_unique_for_key(nonce_bytes)?;
  /// let mut in_out = ciphertext_with_tag.to_vec();
  /// key.open_in_place(nonce, Aad::empty(), &mut in_out)?
  /// ```
  static Future<Uint8List> decrypt({
    required Uint8List key,
    required Uint8List encryptedData,
  }) async {
    assert(key.length == _keyLengthBytes, '密钥必须 32 字节 (AES-256)');
    if (encryptedData.length < _nonceLengthBytes + _macLengthBytes) {
      throw const FormatException('加密数据长度过短');
    }
    final aes = AesGcm.with256bits();
    final secretKey = SecretKey(key);
    // 1) 拆分 nonce / ciphertext / mac
    final nonce = encryptedData.sublist(0, _nonceLengthBytes);
    final macStart = encryptedData.length - _macLengthBytes;
    final ciphertext = encryptedData.sublist(_nonceLengthBytes, macStart);
    final mac = encryptedData.sublist(macStart);
    // 2) 用 cryptography 包 SecretBox 装 ciphertext + mac,再解密
    final box = SecretBox(ciphertext, nonce: nonce, mac: Mac(mac));
    final clearBytes = await aes.decrypt(box, secretKey: secretKey);
    return Uint8List.fromList(clearBytes);
  }

  /// 加密安全随机字节 (浏览器走 crypto.getRandomValues, VM 走 Random.secure).
  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = rng.nextInt(256);
    }
    return out;
  }
}
