/// 原生平台 (Android/iOS/Windows/macOS/Linux) 的 IsarStore 实现
///
/// 该实现内部委托给 [IsarUtil] 静态类,业务代码无需迁移即可同时使用
/// `IsarUtil.xxx` 与 `PlatformStorage.instance.xxx` 两种调用方式。
///
/// 条件 import 入口: `isar_io.dart`
library;

import 'dart:async';

import 'package:moodiary/common/models/isar/category.dart';
import 'package:moodiary/common/models/isar/diary.dart';
import 'package:moodiary/common/models/isar/font.dart';
import 'package:moodiary/common/models/isar/sync_record.dart';
import 'package:moodiary/common/models/map.dart';
import 'package:moodiary/persistence/isar.dart';
import 'package:moodiary/platform/storage/isar_stub.dart';

class NativeIsarStore implements IsarStore {
  @override
  Future<void> init() => IsarUtil.initIsar();

  @override
  Future<void> close() async {
    // IsarUtil 静态方法无显式 close;复用 clearIsar 清空(若需要)
    // 这里保持空实现;调用方可在 dispose 时调用
  }

  @override
  Stream<List<Diary>> watchAllDiaries() {
    // Isar 的 watchLazy 只在写入时通知,不带载荷;为业务方方便
    // 每次都查一次最新全量作为快照.
    return IsarUtil.instance.diarys.watchLazy().asyncMap((_) {
      return IsarUtil.getAllDiariesSorted();
    });
  }

  @override
  Future<List<Diary>> getAllDiaries() => IsarUtil.getAllDiaries();

  @override
  Future<List<Diary>> getAllDiariesSorted() => IsarUtil.getAllDiariesSorted();

  @override
  Future<Diary?> getDiaryByID(int isarId) => IsarUtil.getDiaryByID(isarId);

  @override
  Future<Diary?> getDiaryByUuid(String uuid) async {
    // IsarUtil 原生接口按 isarId 查询;按 uuid 需扫描(仅 MVP 兜底)
    final all = await IsarUtil.getAllDiaries();
    for (final d in all) {
      if (d.id == uuid) return d;
    }
    return null;
  }

  @override
  Future<void> insertADiary(Diary diary) => IsarUtil.insertADiary(diary);

  @override
  Future<void> updateADiary({Diary? oldDiary, required Diary newDiary}) =>
      IsarUtil.updateADiary(oldDiary: oldDiary, newDiary: newDiary);

  @override
  Future<bool> deleteADiary(int isarId) => IsarUtil.deleteADiary(isarId);

  @override
  Future<List<Diary>> getRecycleBinDiaries() => IsarUtil.getRecycleBinDiaries();

  @override
  Future<List<Diary>> getDiaryByMonth(int year, int month) =>
      IsarUtil.getDiaryByMonth(year, month);

  @override
  Future<List<Diary>> getDiariesByDateRange(
    DateTime start,
    DateTime end, {
    bool all = true,
  }) => IsarUtil.getDiariesByDateRange(start, end, all: all);

  @override
  Future<List<Diary>> getDiaryByDay(DateTime time) =>
      IsarUtil.getDiaryByDay(time);

  @override
  Future<List<Diary>> getDiaryByCategory(
    String? categoryId,
    int offset,
    int limit,
  ) => IsarUtil.getDiaryByCategory(categoryId, offset, limit);

  @override
  Future<List<Diary>> getDiary(int offset, int limit) =>
      IsarUtil.getDiary(offset, limit);

  @override
  Future<List<Diary>> searchDiaries({required List<String> queryList}) =>
      IsarUtil.searchDiaries(queryList: queryList);

  @override
  Future<List<Diary>> searchDiariesByTag(String value) =>
      IsarUtil.searchDiariesByTag(value);

  @override
  Future<int> countShowDiary() => IsarUtil.countShowDiary();

  @override
  int countAllDiary() => IsarUtil.countAllDiary();

  @override
  Future<List<List<String>>> getWeatherByDateRange(
    DateTime start,
    DateTime end,
  ) => IsarUtil.getWeatherByDateRange(start, end);

  @override
  Future<List<double>> getMoodByDateRange(DateTime start, DateTime end) =>
      IsarUtil.getMoodByDateRange(start, end);

  @override
  Future<List<String>> getContentList() => IsarUtil.getContentList();

  @override
  Future<List<DiaryMapItem>> getAllMapItem() => IsarUtil.getAllMapItem();

  @override
  List<Category> getAllCategory() => IsarUtil.getAllCategory();

  @override
  Future<List<Category>> getAllCategoryAsync() =>
      IsarUtil.getAllCategoryAsync();

  @override
  Category? getCategoryName(String id) => IsarUtil.getCategoryName(id);

  @override
  Future<bool> insertACategory(Category category) =>
      IsarUtil.insertACategory(category);

  @override
  Future<bool> updateACategory(Category category) =>
      IsarUtil.updateACategory(category);

  @override
  Future<bool> deleteACategory(String id) => IsarUtil.deleteACategory(id);

  @override
  int countCategories() => IsarUtil.countCategories();

  @override
  Future<void> addSyncRecord(SyncRecord record) =>
      IsarUtil.addSyncRecord(record);

  @override
  Future<List<SyncRecord>> getSyncRecords() => IsarUtil.getSyncRecords();

  @override
  Future<void> deleteSyncRecord(int id) => IsarUtil.deleteSyncRecord(id);

  @override
  Future<List<Font>> getAllFonts() => IsarUtil.getAllFonts();

  @override
  Future<void> insertAFont(Font font) => IsarUtil.insertAFont(font);

  @override
  Future<Font?> getFontByFontFamily(String fontFamily) =>
      IsarUtil.getFontByFontFamily(fontFamily);

  @override
  Future<bool> deleteFont(int id) => IsarUtil.deleteFont(id);

  @override
  Future<void> clearIsar() => IsarUtil.clearIsar();

  @override
  Future<void> dataMigration(String path) => IsarUtil.dataMigration(path);

  @override
  Map<String, dynamic> getSize() => IsarUtil.getSize();
}
