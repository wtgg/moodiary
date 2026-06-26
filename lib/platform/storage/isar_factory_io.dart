/// IO (Mobile/Desktop) 平台的 IsarStore 工厂
///
/// 通过条件 import 在 isar_io.dart 中选择,这里只负责实例化。
library;

import 'package:moodiary/platform/storage/isar_stub.dart';
import 'package:moodiary/platform/storage/native_isar_store.dart';

Future<IsarStore> createIsarStore() async {
  return NativeIsarStore();
}
