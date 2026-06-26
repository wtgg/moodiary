/// Web 平台的 IsarStore 工厂 (基于 hive_ce)
///
/// 通过条件 import 在 isar_web.dart 中选择,这里只负责实例化。
library;

import 'package:moodiary/platform/storage/isar_stub.dart';
import 'package:moodiary/platform/storage/web_isar_store.dart';

Future<IsarStore> createIsarStore() async {
  return WebIsarStore();
}
