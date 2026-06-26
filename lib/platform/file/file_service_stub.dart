/// 平台文件系统抽象接口
///
/// - IO:基于 dart:io File,实际写入 path_provider 文档目录
/// - Web:基于 IndexedDB(idb_shim),显示走 Blob URL
library;

import 'dart:typed_data';

/// 平台文件系统抽象接口
abstract class PlatformFileService {
  static late final PlatformFileService instance;

  /// 初始化(打开 IndexedDB / 创建目录)
  Future<void> init();

  /// 解析媒体相对路径为可用路径
  /// - IO:返回绝对路径
  /// - Web:返回 `blob:http://...` URL(数据来自 IndexedDB)
  Future<String> resolveMediaPath(String relativePath);

  /// 读取字节
  Future<Uint8List> readBytes(String relativePath);

  /// 写入字节
  Future<void> writeBytes(String relativePath, Uint8List bytes, {String? mime});

  /// 删除文件
  Future<void> deleteFile(String relativePath);

  /// 列出目录下所有文件
  Future<List<String>> listFiles(String dir);

  /// 文件是否存在
  Future<bool> exists(String relativePath);
}
