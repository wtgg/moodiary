/// Web 平台文件系统实现 (基于 IndexedDB)
///
/// P0 阶段 stub:仅 API 签名完整,真实实现待 P5 阶段补全。
library;

import 'dart:typed_data';

import 'package:moodiary/platform/file/file_service_stub.dart';

class WebFileService implements PlatformFileService {
  /// path -> Blob URL 缓存(LRU 控制内存)
  final Map<String, String> _blobUrlCache = <String, String>{};

  /// path -> 字节缓存(读优化)
  final Map<String, Uint8List> _bytesCache = <String, Uint8List>{};

  @override
  Future<void> init() async {
    // TODO(P5): 打开 IndexedDB ObjectStore `media`
    // 当前 P0 阶段所有读写走内存 Map,刷新页面后数据丢失
    // MVP 阶段该限制可接受,因 WebDAV 同步后会重新下载
  }

  @override
  Future<String> resolveMediaPath(String relativePath) async {
    final cached = _blobUrlCache[relativePath];
    if (cached != null) return cached;
    // TODO(P5): 从 IndexedDB 取字节 -> blob -> createObjectURL
    // 当前返回伪 URL,UI 用 Image.memory 兜底
    return 'memory://$relativePath';
  }

  @override
  Future<Uint8List> readBytes(String relativePath) async {
    final cached = _bytesCache[relativePath];
    if (cached != null) return cached;
    throw UnsupportedError('WebFileService.readBytes: P5');
  }

  @override
  Future<void> writeBytes(
    String relativePath,
    Uint8List bytes, {
    String? mime,
  }) async {
    _bytesCache[relativePath] = bytes;
    // TODO(P5): 写入 IndexedDB
  }

  @override
  Future<void> deleteFile(String relativePath) async {
    final url = _blobUrlCache.remove(relativePath);
    if (url != null) {
      // URL.revokeObjectURL(url); // browser API
    }
    _bytesCache.remove(relativePath);
  }

  @override
  Future<List<String>> listFiles(String dir) async {
    return _bytesCache.keys.where((k) => k.startsWith('$dir/')).toList();
  }

  @override
  Future<bool> exists(String relativePath) async =>
      _bytesCache.containsKey(relativePath);
}
