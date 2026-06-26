/// WebDAV 同步用的本地媒体文件 I/O 桥接 (P3)
///
/// 把 `WebDavUtil` 里 3 处原生 `File(...)` I/O 抽出来,按 [kIsWeb] 选 IO 或
/// Web 路径:
/// - **IO 端**:走 dart:io [File](路径 = `FileUtil.getRealPath(folder, name)`),
///   兼容 P1 之前的 IO 实现
/// - **Web 端**:走 [PlatformFileService] 抽象,Web 上读到的字节直接进内存缓存
///   (P5 接 IndexedDB 之前),刷新后靠 WebDAV 重新下载恢复
///
/// 抽出来的好处:
/// - `WebDavUtil` 不用关心 kIsWeb,只调 3 个顶级函数
/// - 单测可以独立验证两条分支,不依赖 WebDavUtil 整体耦合
///
/// **注意**:`kIsWeb` 是 `bool.fromEnvironment('dart.library.js_util')`
/// (编译期常量),VM 测试时固定为 `false`。所以 Web 分支的测试逻辑放在
/// 测试文件里用 mock [PlatformFileService] + 直接调它来验证 IO 契约。
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:moodiary/platform/file/file_service_stub.dart';
import 'package:moodiary/utils/file_util.dart';

/// 删除本地媒体文件(图片/音频/视频/缩略图等)。
///
/// `folder` 是媒体类型(image/audio/video/thumbnail),`name` 是文件名。
Future<void> deleteLocalMedia(String folder, String name) async {
  if (kIsWeb) {
    await PlatformFileService.instance.deleteFile('$folder/$name');
    return;
  }
  await FileUtil.deleteFile(FileUtil.getRealPath(folder, name));
}

/// 读本地媒体字节(WebDAV 上传前用)。
Future<Uint8List> readLocalMediaBytes(String folder, String name) async {
  if (kIsWeb) {
    return PlatformFileService.instance.readBytes('$folder/$name');
  }
  return File(FileUtil.getRealPath(folder, name)).readAsBytes();
}

/// 写本地媒体字节(WebDAV 下载后用)。
Future<void> writeLocalMediaBytes(
  String folder,
  String name,
  Uint8List bytes,
) async {
  if (kIsWeb) {
    await PlatformFileService.instance.writeBytes('$folder/$name', bytes);
    return;
  }
  await File(
    FileUtil.getRealPath(folder, name),
  ).writeAsBytes(bytes, flush: true);
}
