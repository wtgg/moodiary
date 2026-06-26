/// IO 平台安全存储实现 - 直接复用 flutter_secure_storage
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moodiary/platform/secure/secure_stub.dart';

class NativeSecureStorage implements PlatformSecureStorage {
  final _storage = const FlutterSecureStorage(aOptions: AndroidOptions());

  @override
  Future<void> init() async {}

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<bool> containsKey(String key) => _storage.containsKey(key: key);
}
