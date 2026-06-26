/// Web 平台安全存储实现
///
/// P0 stub:暂时使用 IndexedDB 存原文(Web 端没有 Keychain 等价物)。
/// 安全注意事项:
/// - 浏览器 IndexedDB 可被同源脚本读取,无法做到 Keystore 级别的硬件隔离
/// - MVP 阶段可接受:用户理解 WebDAV 凭据存在本地
/// - P2 阶段应叠加一层 Web Crypto AES-GCM,key 来自 PBKDF2(用户登录密码)
library;

import 'package:hive_ce/hive.dart';
import 'package:moodiary/platform/secure/secure_stub.dart';

class WebSecureStorage implements PlatformSecureStorage {
  static const _boxName = 'moodiary_web_secure';

  late Box<String> _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox<String>(_boxName);
  }

  @override
  Future<String?> read(String key) async => _box.get(key);

  @override
  Future<void> write(String key, String value) async {
    await _box.put(key, value);
  }

  @override
  Future<void> delete(String key) async => _box.delete(key);

  @override
  Future<bool> containsKey(String key) async => _box.containsKey(key);
}
