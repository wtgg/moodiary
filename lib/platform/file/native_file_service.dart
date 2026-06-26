/// IO 平台文件系统实现 (基于 dart:io File)
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:moodiary/platform/file/file_service_stub.dart';

class NativeFileService implements PlatformFileService {
  late Directory _baseDir;

  @override
  Future<void> init() async {
    _baseDir = await getApplicationDocumentsDirectory();
  }

  /// 将相对路径解析为绝对路径(基于应用文档目录)
  String _resolve(String relativePath) {
    return p.join(_baseDir.path, relativePath);
  }

  @override
  Future<String> resolveMediaPath(String relativePath) async {
    return _resolve(relativePath);
  }

  @override
  Future<Uint8List> readBytes(String relativePath) async {
    return await File(_resolve(relativePath)).readAsBytes();
  }

  @override
  Future<void> writeBytes(
    String relativePath,
    Uint8List bytes, {
    String? mime,
  }) async {
    final full = _resolve(relativePath);
    await File(full).create(recursive: true);
    await File(full).writeAsBytes(bytes, flush: true);
  }

  @override
  Future<void> deleteFile(String relativePath) async {
    final f = File(_resolve(relativePath));
    if (await f.exists()) await f.delete();
  }

  @override
  Future<List<String>> listFiles(String dir) async {
    final d = Directory(_resolve(dir));
    if (!await d.exists()) return [];
    return d
        .listSync()
        .whereType<File>()
        .map((f) => p.relative(f.path, from: _baseDir.path))
        .toList();
  }

  @override
  Future<bool> exists(String relativePath) async {
    return File(_resolve(relativePath)).exists();
  }
}
