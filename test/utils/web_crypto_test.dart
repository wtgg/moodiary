/// WebCrypto 端到端验证测试 (P2.4)
///
/// 读取 Python fixture 脚本生成的 test/fixtures/aes_android_fixture.json,
/// 验证 Web 端 WebCrypto.decrypt() 能字节对齐还原 Android 端 Rust ring
/// AES-256-GCM + PBKDF2-HMAC-SHA256 协议加密的密文.
///
/// 关键验证点:
/// - WebCrypto.deriveKey(salt, userKey) → 与 fixture 的 derivedKeyHex 一致
/// - WebCrypto.decrypt(key, encryptedData) → 明文与 fixture 的 plaintext 一致
/// - WebCrypto.encrypt → decrypt 往返 (round-trip) 一致
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodiary/utils/web_crypto.dart';

class _FixtureCase {
  _FixtureCase({
    required this.name,
    required this.salt,
    required this.userKey,
    required this.plaintext,
    required this.derivedKey,
    required this.encryptedData,
  });

  final String name;
  final String salt;
  final String userKey;
  final String plaintext;
  final Uint8List derivedKey; // 32B
  final Uint8List encryptedData; // [nonce(12) ‖ ct(N) ‖ mac(16)]
}

/// 把 hex 字符串("aabbcc")解析成字节序列([0xaa, 0xbb, 0xcc])。
///
/// 注意:绝不能用 `codeUnits.where(...).map(int.parse(_, radix: 16))`,
/// 那会把 hex 字符串当成单字符 hex digit 序列,64 字符的 hex 串会解析成
/// 64 个 0..15 的小字节(完全错误).每两个 ASCII 字符解析为一个字节.
Uint8List _hexToBytes(String hex) {
  final cleaned = hex.replaceAll(RegExp(r'\s'), '');
  if (cleaned.length.isOdd) {
    throw FormatException('hex 字符串长度必须为偶数,实际 ${cleaned.length}: $hex');
  }
  final out = Uint8List(cleaned.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(cleaned.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

List<_FixtureCase> _loadFixtures() {
  final f = File('test/fixtures/aes_android_fixture.json');
  if (!f.existsSync()) {
    throw StateError(
      'Fixture 文件不存在: ${f.absolute.path}\n'
      '请先跑: uv run --no-project tools/gen_aes_fixture.py',
    );
  }
  final json = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  final cases = (json['cases'] as List).cast<Map<String, dynamic>>();
  return cases.map((c) {
    return _FixtureCase(
      name: c['name'] as String,
      salt: c['salt'] as String,
      userKey: c['userKey'] as String,
      plaintext: c['plaintext'] as String,
      derivedKey: _hexToBytes(c['derivedKeyHex'] as String), // 32B
      encryptedData: _hexToBytes(
        c['encryptedDataHex'] as String,
      ), // [nonce(12) ‖ ct(N) ‖ mac(16)]
    );
  }).toList();
}

void main() {
  // 与 P1.4 web_isar_store_test.dart 一致:在 Linux runner 上
  // WebCrypto 走 cryptography 包纯 Dart 实现(浏览器上走 WebCrypto
  // SubtleCrypto 后端). 这里不需要 hive,但需要 dart:io 读 fixture.
  final cases = _loadFixtures();

  setUpAll(() {
    // 检查 dart:io 可用(纯 VM 跑测试,非浏览器)
    if (!Platform.isLinux && !Platform.isMacOS && !Platform.isWindows) {
      throw StateError('不支持的平台: ${Platform.operatingSystem}');
    }
  });

  for (final c in cases) {
    group('AES fixture: ${c.name}', () {
      test('WebCrypto.deriveKey 字节对齐 Android 端 Rust PBKDF2', () async {
        final derived = await WebCrypto.deriveKey(
          salt: c.salt,
          userKey: c.userKey,
        );
        expect(derived.length, 32, reason: 'PBKDF2 应输出 32 字节 (AES-256)');
        expect(
          derived.toList(),
          c.derivedKey.toList(),
          reason: 'Web 端 PBKDF2 输出与 Android 端 Rust ring 必须字节一致',
        );
      });

      test('WebCrypto.decrypt 还原 Android 端 AES-GCM 密文', () async {
        final clearBytes = await WebCrypto.decrypt(
          key: c.derivedKey,
          encryptedData: c.encryptedData,
        );
        final clear = utf8.decode(clearBytes);
        expect(clear, c.plaintext, reason: 'Web 端解密必须与 Android 端明文完全一致');
      });

      test('WebCrypto 端到端 round-trip (encrypt → decrypt)', () async {
        // 用 fixture 里的 key 加密同一段 plaintext,
        // 再用同一 key 解密,验证结果与原始 plaintext 一致.
        final reEncrypted = await WebCrypto.encrypt(
          key: c.derivedKey,
          data: utf8.encode(c.plaintext),
        );
        // 加密结果应该是 [nonce(12) ‖ ct(N) ‖ mac(16)],长度至少 12+16=28 字节
        expect(
          reEncrypted.length,
          greaterThanOrEqualTo(28),
          reason: '密文至少 28 字节 (nonce 12 + mac 16)',
        );
        // 重新解密应得到原文
        final reDecrypted = await WebCrypto.decrypt(
          key: c.derivedKey,
          encryptedData: reEncrypted,
        );
        expect(
          utf8.decode(reDecrypted),
          c.plaintext,
          reason: 'WebCrypto encrypt → decrypt 往返必须一致',
        );
      });
    });
  }
}
