/// Web 平台的 IsarStore 实现 (基于 hive_ce)
///
/// 当前版本为 P0 阶段 MVP stub:
/// - 支持基础 CRUD(在内存中持久化到 hive_ce 的 box)
/// - 不支持复杂查询(分词 / 标签搜索)
/// - 不支持事务合并写入
///
/// 后续 P1 阶段补全:
/// - 复杂查询 `where().equalTo()` / `.findAll()` 等价
/// - 全局变更通知 `Stream` of `List` of `Diary`
/// - 增量同步触发
library;

import 'dart:async';

import 'package:hive_ce/hive.dart';
import 'package:moodiary/common/models/isar/category.dart';
import 'package:moodiary/common/models/isar/diary.dart';
import 'package:moodiary/common/models/isar/font.dart';
import 'package:moodiary/common/models/isar/sync_record.dart';
import 'package:moodiary/common/models/map.dart';
import 'package:moodiary/platform/storage/adapters/category_adapter.dart';
import 'package:moodiary/platform/storage/adapters/diary_adapter.dart';
import 'package:moodiary/platform/storage/adapters/diary_map_item_adapter.dart';
import 'package:moodiary/platform/storage/adapters/font_adapter.dart';
import 'package:moodiary/platform/storage/adapters/sync_record_adapter.dart';
import 'package:moodiary/platform/storage/isar_stub.dart';

class WebIsarStore implements IsarStore {
  static const _diaryBoxName = 'moodiary_web_diaries';
  static const _categoryBoxName = 'moodiary_web_categories';
  static const _fontBoxName = 'moodiary_web_fonts';
  static const _syncBoxName = 'moodiary_web_sync_records';

  late Box<Diary> _diaryBox;
  late Box<Category> _categoryBox;
  late Box<Font> _fontBox;
  late Box<SyncRecord> _syncBox;

  final StreamController<List<Diary>> _diaryChanges =
      StreamController.broadcast();

  @override
  Future<void> init() async {
    // 注册 5 个 TypeAdapter (P1.2 新增). Hive 在 openBox 之前
    // 必须先 registerAdapter,否则反序列化时找不到 typeId 对应的工厂.
    if (!Hive.isAdapterRegistered(10)) {
      Hive.registerAdapter(DiaryAdapter());
    }
    if (!Hive.isAdapterRegistered(11)) {
      Hive.registerAdapter(CategoryAdapter());
    }
    if (!Hive.isAdapterRegistered(12)) {
      Hive.registerAdapter(FontAdapter());
    }
    if (!Hive.isAdapterRegistered(13)) {
      Hive.registerAdapter(SyncRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(14)) {
      Hive.registerAdapter(DiaryMapItemAdapter());
    }
    _diaryBox = await Hive.openBox<Diary>(_diaryBoxName);
    _categoryBox = await Hive.openBox<Category>(_categoryBoxName);
    _fontBox = await Hive.openBox<Font>(_fontBoxName);
    _syncBox = await Hive.openBox<SyncRecord>(_syncBoxName);
  }

  @override
  Stream<List<Diary>> watchAllDiaries() {
    // 复用 P0 阶段已建的 _diaryChanges broadcast 流.
    // 每次 insert/update/delete/clear 都会 add 一次最新全量.
    return _diaryChanges.stream;
  }

  @override
  Future<void> close() async {
    await _diaryBox.close();
    await _categoryBox.close();
    await _fontBox.close();
    await _syncBox.close();
    await _diaryChanges.close();
  }

  // ---- Diary ----

  @override
  Future<List<Diary>> getAllDiaries() async => _diaryBox.values.toList();

  @override
  Future<List<Diary>> getAllDiariesSorted() async {
    final list = _diaryBox.values.where((d) => d.show).toList()
      ..sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Future<Diary?> getDiaryByID(int isarId) async {
    for (final d in _diaryBox.values) {
      if (d.isarId == isarId) return d;
    }
    return null;
  }

  @override
  Future<Diary?> getDiaryByUuid(String uuid) async {
    for (final d in _diaryBox.values) {
      if (d.id == uuid) return d;
    }
    return null;
  }

  @override
  Future<void> insertADiary(Diary diary) async {
    await _diaryBox.put(diary.id, diary);
    _diaryChanges.add(await getAllDiaries());
  }

  @override
  Future<void> updateADiary({Diary? oldDiary, required Diary newDiary}) async {
    newDiary.lastModified = DateTime.now();
    await _diaryBox.put(newDiary.id, newDiary);
    _diaryChanges.add(await getAllDiaries());
  }

  @override
  Future<bool> deleteADiary(int isarId) async {
    final diary = await getDiaryByID(isarId);
    if (diary == null) return false;
    await _diaryBox.delete(diary.id);
    _diaryChanges.add(await getAllDiaries());
    return true;
  }

  @override
  Future<List<Diary>> getRecycleBinDiaries() async {
    final list = _diaryBox.values.where((d) => !d.show).toList()
      ..sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  // ---- 查询 ----

  @override
  Future<List<Diary>> getDiaryByMonth(int year, int month) async {
    final list = _diaryBox.values.where((d) {
      if (!d.show) return false;
      return d.time.year == year && d.time.month == month;
    }).toList()..sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Future<List<Diary>> getDiariesByDateRange(
    DateTime start,
    DateTime end, {
    bool all = true,
  }) async {
    return _diaryBox.values.where((d) {
      if (!all && !d.show) return false;
      return !d.time.isBefore(start) && !d.time.isAfter(end);
    }).toList()..sort((a, b) => b.time.compareTo(a.time));
  }

  @override
  Future<List<Diary>> getDiaryByDay(DateTime time) async {
    return _diaryBox.values.where((d) {
      if (!d.show) return false;
      return d.time.year == time.year &&
          d.time.month == time.month &&
          d.time.day == time.day;
    }).toList()..sort((a, b) => b.time.compareTo(a.time));
  }

  @override
  Future<List<Diary>> getDiaryByCategory(
    String? categoryId,
    int offset,
    int limit,
  ) async {
    final filtered = _diaryBox.values.where((d) {
      if (!d.show) return false;
      if (categoryId != null && d.categoryId != categoryId) return false;
      return true;
    }).toList()..sort((a, b) => b.time.compareTo(a.time));
    if (offset >= filtered.length) return [];
    final end = (offset + limit).clamp(0, filtered.length).toInt();
    return filtered.sublist(offset, end);
  }

  @override
  Future<List<Diary>> getDiary(int offset, int limit) async {
    final list = _diaryBox.values.toList();
    if (offset >= list.length) return [];
    final end = (offset + limit).clamp(0, list.length).toInt();
    return list.sublist(offset, end);
  }

  @override
  Future<List<Diary>> searchDiaries({required List<String> queryList}) async {
    if (queryList.isEmpty) return [];
    final lower = queryList.map((q) => q.toLowerCase()).toList();
    final results = <Diary>{};
    for (final d in _diaryBox.values) {
      if (!d.show) continue;
      final hay = '${d.title}\n${d.contentText}'.toLowerCase();
      for (final q in lower) {
        if (hay.contains(q)) {
          results.add(d);
          break;
        }
      }
    }
    final list = results.toList()..sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Future<List<Diary>> searchDiariesByTag(String value) async {
    return _diaryBox.values
        .where((d) => d.show && d.tags.contains(value))
        .toList();
  }

  @override
  Future<int> countShowDiary() async =>
      _diaryBox.values.where((d) => d.show).length;

  @override
  int countAllDiary() => _diaryBox.length;

  @override
  Future<List<List<String>>> getWeatherByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final result = <List<String>>[];
    final days = <String>{};
    for (final d in _diaryBox.values) {
      if (!d.show) continue;
      if (d.time.isBefore(start) || d.time.isAfter(end)) continue;
      final dayKey = '${d.time.year}-${d.time.month}-${d.time.day}';
      if (days.add(dayKey)) {
        result.add(d.weather);
      }
    }
    return result;
  }

  @override
  Future<List<double>> getMoodByDateRange(DateTime start, DateTime end) async {
    final result = <double>[];
    final days = <String>{};
    for (final d in _diaryBox.values) {
      if (!d.show) continue;
      if (d.time.isBefore(start) || d.time.isAfter(end)) continue;
      final dayKey = '${d.time.year}-${d.time.month}-${d.time.day}';
      if (days.add(dayKey)) {
        result.add(d.mood);
      }
    }
    return result;
  }

  @override
  Future<List<String>> getContentList() async {
    return _diaryBox.values
        .where((d) => d.show)
        .map((d) => d.contentText)
        .toList();
  }

  @override
  Future<List<DiaryMapItem>> getAllMapItem() async {
    return <DiaryMapItem>[];
  }

  // ---- Category ----

  @override
  List<Category> getAllCategory() {
    final list = _categoryBox.values.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  @override
  Future<List<Category>> getAllCategoryAsync() async => getAllCategory();

  @override
  Category? getCategoryName(String id) => _categoryBox.get(id);

  @override
  Future<bool> insertACategory(Category category) async {
    final existing = _categoryBox.values.cast<Category?>().firstWhere(
      (c) => c?.categoryName == category.categoryName && c?.id != category.id,
      orElse: () => null,
    );
    if (existing != null) {
      category.categoryName =
          '${category.categoryName}_${DateTime.now().millisecondsSinceEpoch}';
    }
    await _categoryBox.put(category.id, category);
    return existing == null;
  }

  @override
  Future<bool> updateACategory(Category category) async =>
      insertACategory(category);

  @override
  Future<bool> deleteACategory(String id) async {
    final hasUsage = _diaryBox.values.any((d) => d.categoryId == id);
    if (hasUsage) return false;
    await _categoryBox.delete(id);
    return true;
  }

  @override
  int countCategories() => _categoryBox.length;

  // ---- SyncRecord ----

  @override
  Future<void> addSyncRecord(SyncRecord record) async {
    await _syncBox.put(record.syncId, record);
  }

  @override
  Future<List<SyncRecord>> getSyncRecords() async => _syncBox.values.toList();

  @override
  Future<void> deleteSyncRecord(int id) async {
    for (final r in _syncBox.values) {
      if (r.isarId == id) {
        await _syncBox.delete(r.syncId);
        return;
      }
    }
  }

  // ---- Font ----

  @override
  Future<List<Font>> getAllFonts() async => _fontBox.values.toList();

  @override
  Future<void> insertAFont(Font font) async {
    await _fontBox.put(font.fontFamily, font);
  }

  @override
  Future<Font?> getFontByFontFamily(String fontFamily) async {
    return _fontBox.values.cast<Font?>().firstWhere(
      (f) => f?.fontFamily == fontFamily,
      orElse: () => null,
    );
  }

  @override
  Future<bool> deleteFont(int id) async {
    final font = _fontBox.values.cast<Font?>().firstWhere(
      (f) => f?.id == id,
      orElse: () => null,
    );
    if (font == null) return false;
    await _fontBox.delete(font.fontFamily);
    return true;
  }

  // ---- 管理 ----

  @override
  Future<void> clearIsar() async {
    await _diaryBox.clear();
    await _categoryBox.clear();
    await _fontBox.clear();
    await _syncBox.clear();
    _diaryChanges.add(<Diary>[]);
  }

  @override
  Future<void> dataMigration(String path) async {
    throw UnsupportedError('WebIsarStore.dataMigration: P2');
  }

  @override
  Map<String, dynamic> getSize() {
    return {'bytes': _diaryBox.length, 'units': 'count'};
  }
}
