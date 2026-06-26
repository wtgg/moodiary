/// WebDAV 本地 I/O 桥接契约测试 (P3)
///
/// **测试范围**: 验证 `lib/platform/file/webdav_local_io.dart` 暴露的 3 个
/// helper 依赖的 [PlatformFileService] 抽象层在 Web 端正确工作。
///
/// **为什么不在 VM 测试里直接调顶层 helper**:
/// - IO 分支走 dart:io [File],真实路径 = `FileUtil.getRealPath(folder, name)`
///   = `path_provider.getApplicationDocumentsDirectory()` + 相对路径
/// - `flutter test` (Linux runner) 没有 path_provider 插件,
///   调 IO 分支会抛 `MissingPluginException`
/// - `kIsWeb` 是编译期常量(`bool.fromEnvironment('dart.library.js_util')`),
///   VM 测试下固定 `false`,运行时无法翻转
///
/// **测试策略**:
/// 直接测试 `WebFileService` 实现,验证:
/// 1. writeBytes → readBytes round-trip 字节不变(模拟 WebDAV 下载后再读)
/// 2. deleteFile 清空缓存(模拟 WebDAV 删除本地文件)
/// 3. 不同 folder 隔离(image/audio/video/thumbnail)
/// 4. 同路径覆盖(模拟重新下载)
/// 5. readBytes 走字节缓存,不走磁盘(P0 阶段实现)
///
/// 这些契约就是 webdav_local_io.dart Web 分支调用的真实行为。
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodiary/platform/file/web_file_service.dart';

void main() {
  group('WebFileService Web 端契约 (P3 上游依赖)', () {
    late WebFileService svc;

    setUp(() {
      svc = WebFileService();
      // P5 前 init() 是 no-op,这里仍调一次走完契约
    });

    test('write → read round-trip 字节不变 (WebDAV 下载后能读到)', () async {
      const path = 'image/foo.png';
      final payload = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47]);

      await svc.writeBytes(path, payload);
      final readBack = await svc.readBytes(path);

      expect(readBack, payload);
    });

    test('delete 后 readBytes 抛 UnsupportedError (P5 前不支持持久化)', () async {
      const path = 'audio/clip.m4a';
      await svc.writeBytes(path, Uint8List.fromList([1, 2, 3]));

      await svc.deleteFile(path);

      // P0/P3 阶段 Web 上 bytes 缓存被 delete 清空,readBytes 抛 P5
      expect(() => svc.readBytes(path), throwsA(isA<UnsupportedError>()));
    });

    test('不同 folder 互不污染 (image/audio/video/thumbnail)', () async {
      await svc.writeBytes('image/a.png', Uint8List.fromList([1]));
      await svc.writeBytes('audio/a.m4a', Uint8List.fromList([2]));
      await svc.writeBytes('video/a.mp4', Uint8List.fromList([3]));
      await svc.writeBytes('thumbnail/a.jpeg', Uint8List.fromList([4]));

      expect((await svc.readBytes('image/a.png')).single, 1);
      expect((await svc.readBytes('audio/a.m4a')).single, 2);
      expect((await svc.readBytes('video/a.mp4')).single, 3);
      expect((await svc.readBytes('thumbnail/a.jpeg')).single, 4);
    });

    test('同路径 write 覆盖前值 (WebDAV 重新下载场景)', () async {
      const path = 'image/cover.png';
      await svc.writeBytes(path, Uint8List.fromList([1, 2, 3]));
      await svc.writeBytes(path, Uint8List.fromList([4, 5, 6, 7, 8]));

      expect((await svc.readBytes(path)).length, 5);
      expect(await svc.readBytes(path), Uint8List.fromList([4, 5, 6, 7, 8]));
    });

    test('未写入的路径 readBytes 抛 UnsupportedError (P5 前)', () async {
      expect(
        () => svc.readBytes('image/never-written.png'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('resolveMediaPath 在未缓存时返回 memory:// 占位 (P5 前)', () async {
      // P0/P3 阶段 resolveMediaPath 返回伪 URL,
      // 等 P5 接 IndexedDB 后改成 createObjectURL 真实 Blob URL
      final url = await svc.resolveMediaPath('image/photo.png');
      expect(url, 'memory://image/photo.png');
    });

    test('listFiles 按 folder 前缀过滤 (P5 前)', () async {
      await svc.writeBytes('image/a.png', Uint8List.fromList([1]));
      await svc.writeBytes('image/b.png', Uint8List.fromList([2]));
      await svc.writeBytes('audio/c.m4a', Uint8List.fromList([3]));

      final imageFiles = await svc.listFiles('image');
      expect(imageFiles.toSet(), {'image/a.png', 'image/b.png'});
    });

    test('exists 与 readBytes 行为一致 (P5 前)', () async {
      const path = 'video/clip.mp4';
      expect(await svc.exists(path), isFalse);

      await svc.writeBytes(path, Uint8List.fromList([1]));
      expect(await svc.exists(path), isTrue);

      await svc.deleteFile(path);
      expect(await svc.exists(path), isFalse);
    });
  });
}
