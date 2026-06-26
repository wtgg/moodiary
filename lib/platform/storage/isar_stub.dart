/// Isar 持久化抽象接口 (P0 脚手架 - MVP)
/// 由 tools/gen_isar_abstract.py 从 lib/persistence/isar.dart 自动生成,
/// 这里保留人工精简版,只覆盖 MVP 阶段必需的 API。
///
/// - IO 实现: lib/platform/storage/native_isar_store.dart (委托给 IsarUtil)
/// - Web 实现: lib/platform/storage/web_isar_store.dart (基于 hive_ce)
///
/// 工厂 createIsarStore() 通过条件 import 在 platform.dart 入口选择。
library;

import 'package:moodiary/common/models/isar/category.dart';
import 'package:moodiary/common/models/isar/diary.dart';
import 'package:moodiary/common/models/isar/font.dart';
import 'package:moodiary/common/models/isar/sync_record.dart';
import 'package:moodiary/common/models/map.dart';
import 'package:moodiary/platform/storage/isar_factory_io.dart'
    if (dart.library.js_interop) 'package:moodiary/platform/storage/isar_factory_web.dart';

/// Isar 持久化层抽象接口
abstract class IsarStore {
  Future<void> init();
  Future<void> close();

  // ---- 变更通知(P1.3 新增) ----
  // 业务方订阅这个 Stream 可在 Diary 增/改/删/清空时收到全量快照,
  // 用于驱动三栏 UI 的 ListPanel 重建.
  Stream<List<Diary>> watchAllDiaries();

  // ---- Diary CRUD ----
  Future<List<Diary>> getAllDiaries();
  Future<List<Diary>> getAllDiariesSorted();
  Future<Diary?> getDiaryByID(int isarId);
  Future<Diary?> getDiaryByUuid(String uuid);
  Future<void> insertADiary(Diary diary);
  Future<void> updateADiary({Diary? oldDiary, required Diary newDiary});
  Future<bool> deleteADiary(int isarId);
  Future<List<Diary>> getRecycleBinDiaries();

  // ---- Diary 查询 ----
  Future<List<Diary>> getDiaryByMonth(int year, int month);
  Future<List<Diary>> getDiariesByDateRange(
    DateTime start,
    DateTime end, {
    bool all = true,
  });
  Future<List<Diary>> getDiaryByDay(DateTime time);
  Future<List<Diary>> getDiaryByCategory(
    String? categoryId,
    int offset,
    int limit,
  );
  Future<List<Diary>> getDiary(int offset, int limit);
  Future<List<Diary>> searchDiaries({required List<String> queryList});
  Future<List<Diary>> searchDiariesByTag(String value);
  Future<int> countShowDiary();
  int countAllDiary();
  Future<List<List<String>>> getWeatherByDateRange(
    DateTime start,
    DateTime end,
  );
  Future<List<double>> getMoodByDateRange(DateTime start, DateTime end);
  Future<List<String>> getContentList();
  Future<List<DiaryMapItem>> getAllMapItem();

  // ---- Category ----
  List<Category> getAllCategory();
  Future<List<Category>> getAllCategoryAsync();
  Category? getCategoryName(String id);
  Future<bool> insertACategory(Category category);
  Future<bool> updateACategory(Category category);
  Future<bool> deleteACategory(String id);
  int countCategories();

  // ---- SyncRecord ----
  Future<void> addSyncRecord(SyncRecord record);
  Future<List<SyncRecord>> getSyncRecords();
  Future<void> deleteSyncRecord(int id);

  // ---- Font ----
  Future<List<Font>> getAllFonts();
  Future<void> insertAFont(Font font);
  Future<Font?> getFontByFontFamily(String fontFamily);
  Future<bool> deleteFont(int id);

  // ---- 管理 ----
  Future<void> clearIsar();
  Future<void> dataMigration(String path);
  Map<String, dynamic> getSize();
}

/// 平台存储门面,业务代码通过 `PlatformStorage.instance` 访问
class PlatformStorage {
  static late final IsarStore instance;
  static bool _initialized = false;

  /// 在 main.dart 初始化时调用,根据平台选择实现
  static Future<void> init() async {
    if (_initialized) return;
    instance = await createIsarStore();
    await instance.init();
    _initialized = true;
  }
}
