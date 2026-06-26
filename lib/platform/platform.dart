/// Moodiary 平台抽象层门面
///
/// 业务代码统一从此文件导入:
/// ```dart
/// import 'package:moodiary/platform/platform.dart';
/// ```
///
/// 使用方式:
/// ```dart
/// await PlatformBootstrap.init();              // 初始化所有平台服务
/// await PlatformStorage.instance.upsertDiary(diary);  // 持久化
/// await PlatformFileService.instance.readBytes(path);  // 文件
/// await PlatformSecureStorage.instance.read(key);      // 安全存储
/// ```
library;

import 'package:moodiary/platform/file/file_service_stub.dart';
import 'package:moodiary/platform/file/file_factory_io.dart'
    if (dart.library.js_interop) 'package:moodiary/platform/file/file_factory_web.dart';
import 'package:moodiary/platform/secure/secure_factory_io.dart'
    if (dart.library.js_interop) 'package:moodiary/platform/secure/secure_factory_web.dart';
import 'package:moodiary/platform/secure/secure_stub.dart';
import 'package:moodiary/platform/storage/isar_stub.dart';

export 'file/file_service_stub.dart';
export 'secure/secure_stub.dart';
export 'storage/isar_stub.dart';

/// 平台初始化入口(在 main.dart _initSystem() 顶部调用)
class PlatformBootstrap {
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    // 1) 持久化(条件 import 选工厂)
    await PlatformStorage.init();

    // 2) 文件系统
    PlatformFileService.instance = createFileService();
    await PlatformFileService.instance.init();

    // 3) 安全存储
    PlatformSecureStorage.instance = createSecureStorage();
    await PlatformSecureStorage.instance.init();

    _initialized = true;
  }
}
