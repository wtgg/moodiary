/// Hive CE TypeAdapter for [SyncRecord].
///
/// Web 平台持久化适配器 (二进制格式).
/// SyncRecord 是 WebDAV 同步用的变更记录,
/// isarId 是派生字段(从 syncId 算 fastHash)不需要持久化.
/// 4 个字段全部必填,直接顺序读写.
library;

import 'package:hive_ce/hive.dart';
import 'package:moodiary/common/models/isar/sync_record.dart';

class SyncRecordAdapter extends TypeAdapter<SyncRecord> {
  @override
  final int typeId = 13;

  @override
  SyncRecord read(BinaryReader reader) {
    return SyncRecord()
      ..syncId = reader.readString()
      ..diaryId = reader.readString()
      ..diaryJson = reader.readString()
      ..time = DateTime.fromMillisecondsSinceEpoch(reader.readInt())
      ..syncType = SyncType.values[reader.readByte()];
  }

  @override
  void write(BinaryWriter writer, SyncRecord obj) {
    writer
      ..writeString(obj.syncId)
      ..writeString(obj.diaryId)
      ..writeString(obj.diaryJson)
      ..writeInt(obj.time.millisecondsSinceEpoch)
      ..writeByte(obj.syncType.index);
  }
}
