import 'package:isar/isar.dart';
import 'package:moodiary/common/models/isar/fast_hash.dart';
import 'package:uuid/uuid.dart';

part 'sync_record.g.dart';

@collection
class SyncRecord {
  // 业务主键，使用 uuid
  String syncId = const Uuid().v7();

  // 数据库主键，使用 hash 业务主键
  @Id()
  int get isarId => fastHash(syncId);

  // 日记id
  late String diaryId;

  // 日记json
  late String diaryJson;

  late DateTime time = DateTime.now();

  @enumValue
  late SyncType syncType;
}

enum SyncType { upload, download, update, delete }
