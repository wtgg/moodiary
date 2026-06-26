/// 平台安全存储抽象接口 (用户密钥 / WebDAV 凭据)
///
/// - IO:基于 flutter_secure_storage (Android Keystore / iOS Keychain / Windows DPAPI)
/// - Web:基于 IndexedDB + Web Crypto AES-GCM 包装(避免明文 localStorage)
library;

abstract class PlatformSecureStorage {
  static late final PlatformSecureStorage instance;

  Future<void> init();

  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);

  Future<bool> containsKey(String key);
}
