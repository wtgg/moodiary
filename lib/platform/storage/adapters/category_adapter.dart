/// Hive CE TypeAdapter for [Category].
///
/// Web 平台持久化适配器 (二进制格式).
/// Category 只有 3 个字段(全是 String 或 String?),直接顺序读写,
/// parentId 用 bool 哨兵表示可空.
library;

import 'package:hive_ce/hive.dart';
import 'package:moodiary/common/models/isar/category.dart';

class CategoryAdapter extends TypeAdapter<Category> {
  @override
  final int typeId = 11;

  @override
  Category read(BinaryReader reader) {
    return Category()
      ..id = reader.readString()
      ..categoryName = reader.readString()
      ..parentId = reader.readBool() ? reader.readString() : null;
  }

  @override
  void write(BinaryWriter writer, Category obj) {
    writer
      ..writeString(obj.id)
      ..writeString(obj.categoryName)
      ..writeBool(obj.parentId != null);
    if (obj.parentId != null) {
      writer.writeString(obj.parentId!);
    }
  }
}
