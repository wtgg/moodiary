import 'package:isar/isar.dart';
import 'package:moodiary/common/models/isar/fast_hash.dart';
import 'package:path/path.dart';

part 'font.g.dart';

@collection
class Font {
  @Id()
  int get id => fastHash(fontFamily);

  final String fontFileName;

  String get fontFamily => basenameWithoutExtension(fontFileName);

  String get fontType => extension(fontFileName);

  final Map<String, dynamic> fontWghtAxisMap;

  Font({required this.fontFileName, required this.fontWghtAxisMap});
}
