/// Hive CE TypeAdapter for [Diary].
///
/// Web 平台持久化适配器 (二进制格式).
/// 由于 Diary 字段较多(20+),逐字段手写 read/write 避免反射开销,
/// 也保证跨平台字节顺序一致(便于未来支持导出/导入).
library;

import 'package:hive_ce/hive.dart';
import 'package:moodiary/common/models/isar/diary.dart';

class DiaryAdapter extends TypeAdapter<Diary> {
  @override
  final int typeId = 10;

  @override
  Diary read(BinaryReader reader) {
    // 与 write 顺序严格对应.
    return Diary()
      ..id = reader.readString()
      ..categoryId = reader.readString()
      ..title = reader.readString()
      ..content = reader.readString()
      ..contentText = reader.readString()
      ..time = DateTime.fromMillisecondsSinceEpoch(reader.readInt())
      ..lastModified = DateTime.fromMillisecondsSinceEpoch(reader.readInt())
      ..show = reader.readBool()
      ..mood = reader.readDouble()
      ..weather = reader.readStringList()
      ..imageName = reader.readStringList()
      ..audioName = reader.readStringList()
      ..videoName = reader.readStringList()
      ..tags = reader.readStringList()
      ..position = reader.readStringList()
      ..keywords = reader.readStringList()
      ..tokenizer = reader.readStringList()
      ..type = reader.readString()
      ..imageColor = reader.readBool() ? reader.readInt() : null
      ..aspect = reader.readBool() ? reader.readDouble() : null;
  }

  @override
  void write(BinaryWriter writer, Diary obj) {
    writer
      ..writeString(obj.id)
      ..writeString(obj.categoryId ?? '')
      ..writeString(obj.title)
      ..writeString(obj.content)
      ..writeString(obj.contentText)
      ..writeInt(obj.time.millisecondsSinceEpoch)
      ..writeInt(obj.lastModified.millisecondsSinceEpoch)
      ..writeBool(obj.show)
      ..writeDouble(obj.mood)
      ..writeStringList(obj.weather)
      ..writeStringList(obj.imageName)
      ..writeStringList(obj.audioName)
      ..writeStringList(obj.videoName)
      ..writeStringList(obj.tags)
      ..writeStringList(obj.position)
      ..writeStringList(obj.keywords)
      ..writeStringList(obj.tokenizer)
      ..writeString(obj.type)
      ..writeBool(obj.imageColor != null);
    if (obj.imageColor != null) {
      writer.writeInt(obj.imageColor!);
    }
    writer.writeBool(obj.aspect != null);
    if (obj.aspect != null) {
      writer.writeDouble(obj.aspect!);
    }
  }
}
