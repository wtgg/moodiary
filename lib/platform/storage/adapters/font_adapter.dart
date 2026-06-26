/// Hive CE TypeAdapter for [Font].
///
/// Web 平台持久化适配器 (二进制格式).
/// Font 字段含义:
/// - fontFileName 原始字体文件名(路径)
/// - fontWghtAxisMap 字重轴 Map(可变权重字体 metadata)
/// - id/family/type 全部从 fontFileName 派生,无需持久化
library;

import 'package:hive_ce/hive.dart';
import 'package:moodiary/common/models/isar/font.dart';

class FontAdapter extends TypeAdapter<Font> {
  @override
  final int typeId = 12;

  @override
  Font read(BinaryReader reader) {
    final fileName = reader.readString();
    final axisMap = reader.readMap().map(
      (key, value) => MapEntry(key as String, value as dynamic),
    );
    return Font(fontFileName: fileName, fontWghtAxisMap: axisMap);
  }

  @override
  void write(BinaryWriter writer, Font obj) {
    writer
      ..writeString(obj.fontFileName)
      ..writeMap(obj.fontWghtAxisMap);
  }
}
