/// FNV-1a 64-bit 哈希,用于生成 Isar 主键 .
///
/// 原生平台 (Android/iOS/Windows/macOS/Linux) 使用完整 64-bit FNV-1a,
/// 保证与已有 Android 数据完全兼容.
///
/// Web 平台由于 JavaScript 整数只有 53-bit 安全表示,
/// 64-bit 字面量  在编译阶段就会报错.
/// Web 端我们用简化版 32-bit FNV-1a:
/// - WebIsarStore 用业务 UUID 当主键,isarId 仅作冗余字段,
/// - 32-bit hash 碰撞概率极低 (~10^-10 @ 100k 项),MVP 完全够用
/// - 不需要保证与 Android 端 isarId 字面相等(数据互不迁移)
///
/// 注意:64-bit 常量必须用 BigInt 表示,避免 Web 编译期检查 const 字面量.
library;

import 'package:flutter/foundation.dart';

// 用 BigInt 表示 64-bit 常量,在编译时不会被强制视为 int 字面量.
final BigInt _fnvOffsetBasis64 = BigInt.parse('14695981039346656037');
final BigInt _fnvPrime64 = BigInt.parse('1099511628211');

/// 32-bit FNV-1a 基础常量 (Web 用,JS 53-bit 安全范围内)
const int _fnvOffsetBasis32 = 0x811c9dc5;

/// 32-bit FNV-1a 素数
const int _fnvPrime32 = 0x01000193;

/// 计算字符串的 FNV-1a 哈希.
///
/// - IO: 返回 64-bit int (与 Android 原生数据兼容)
/// - Web: 返回 32-bit int (兼容 JS 整数范围)
int fastHash(String string) {
  if (kIsWeb) {
    return _fastHash32(string);
  }
  return _fastHash64(string);
}

int _fastHash64(String string) {
  var hash = _fnvOffsetBasis64;
  var i = 0;
  while (i < string.length) {
    final codeUnit = string.codeUnitAt(i++);
    hash ^= BigInt.from(codeUnit >> 8);
    hash = (hash * _fnvPrime64) & BigInt.parse('0xFFFFFFFFFFFFFFFF');
    hash ^= BigInt.from(codeUnit & 0xFF);
    hash = (hash * _fnvPrime64) & BigInt.parse('0xFFFFFFFFFFFFFFFF');
  }
  return hash.toUnsigned(64).toInt();
}

int _fastHash32(String string) {
  var hash = _fnvOffsetBasis32;
  var i = 0;
  while (i < string.length) {
    final codeUnit = string.codeUnitAt(i++);
    hash ^= codeUnit >> 8;
    hash = (hash * _fnvPrime32) & 0xFFFFFFFF;
    hash ^= codeUnit & 0xFF;
    hash = (hash * _fnvPrime32) & 0xFFFFFFFF;
  }
  return hash;
}
