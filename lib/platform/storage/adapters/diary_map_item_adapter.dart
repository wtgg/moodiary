/// Hive CE TypeAdapter for [DiaryMapItem].
///
/// Web 平台持久化适配器 (二进制格式).
/// DiaryMapItem 承载地图页 POI:坐标 + 日记 id + 封面图名.
/// LatLng 是 latlong2 包的对象,需要拆成 (lat, lng) 两个 double 存储,
/// 反序列化时再构造.
library;

import 'package:hive_ce/hive.dart';
import 'package:latlong2/latlong.dart';
import 'package:moodiary/common/models/map.dart';

class DiaryMapItemAdapter extends TypeAdapter<DiaryMapItem> {
  @override
  final int typeId = 14;

  @override
  DiaryMapItem read(BinaryReader reader) {
    final lat = reader.readDouble();
    final lng = reader.readDouble();
    final id = reader.readInt();
    final cover = reader.readString();
    return DiaryMapItem(LatLng(lat, lng), id, cover);
  }

  @override
  void write(BinaryWriter writer, DiaryMapItem obj) {
    writer
      ..writeDouble(obj.latLng.latitude)
      ..writeDouble(obj.latLng.longitude)
      ..writeInt(obj.id)
      ..writeString(obj.coverImageName);
  }
}
