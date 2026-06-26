/// WebFileService Web 端契约测试 (P3 / P5)
///
/// 覆盖 P5 接入 IndexedDB 后的 WebFileService 行为契约。
/// P5 阶段:写后能从 hive_ce/IndexedDB 读回 (持久化)。
///
/// 在 `flutter test` (Linux runner) 上跑,hive_ce 走 in-memory backend.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:moodiary/platform/file/web_file_service.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('moodiary_web_file_test_');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('WebFileService 单实例契约 (P5 IndexedDB 接入)', () {
    late WebFileService svc;

    setUp(() async {
      svc = WebFileService();
      await svc.init();
      // 每个测试前清空 box,避免跨测试状态污染
      await Hive.box<Uint8List>('moodiary_web_media').clear();
    });

    test('write → read round-trip 字节不变', () async {
      const path = 'image/foo.png';
      final payload = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47]);
      await svc.writeBytes(path, payload);
      expect(await svc.readBytes(path), payload);
    });

    test('delete 后 readBytes 抛 UnsupportedError', () async {
      const path = 'audio/clip.m4a';
      await svc.writeBytes(path, Uint8List.fromList([1, 2, 3]));
      await svc.deleteFile(path);
      expect(
        () => svc.readBytes(path),
        throwsA(isA<UnsupportedError>()),
      );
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
      expect(
        await svc.readBytes(path),
        Uint8List.fromList([4, 5, 6, 7, 8]),
      );
    });

    test('未写入的路径 readBytes 抛 UnsupportedError', () async {
      expect(
        () => svc.readBytes('image/never-written.png'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('resolveMediaPath 在未缓存时返回 memory:// 占位 (非浏览器)',
        () async {
      final url = await svc.resolveMediaPath('image/photo.png');
      expect(url, 'memory://image/photo.png');
    });

    test('listFiles 按 folder 前缀过滤', () async {
      await svc.writeBytes('image/a.png', Uint8List.fromList([1]));
      await svc.writeBytes('image/b.png', Uint8List.fromList([2]));
      await svc.writeBytes('audio/c.m4a', Uint8List.fromList([3]));

      final imageFiles = await svc.listFiles('image');
      expect(imageFiles.toSet(), {'image/a.png', 'image/b.png'});
    });

    test('exists 与 readBytes 行为一致', () async {
      const path = 'video/clip.mp4';
      expect(await svc.exists(path), isFalse);

      await svc.writeBytes(path, Uint8List.fromList([1]));
      expect(await svc.exists(path), isTrue);

      await svc.deleteFile(path);
      expect(await svc.exists(path), isFalse);
    });

    test('同路径覆盖,二次 read 返回新值', () async {
      const path = 'image/repeat.png';
      await svc.writeBytes(path, Uint8List.fromList([0xff]));
      await svc.writeBytes(path, Uint8List.fromList([0x00]));

      final got = await svc.readBytes(path);
      expect(got.single, 0);
    });
  });
}