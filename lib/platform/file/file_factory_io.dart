/// IO 平台 PlatformFileService 工厂
library;

import 'package:moodiary/platform/file/file_service_stub.dart';
import 'package:moodiary/platform/file/native_file_service.dart';

PlatformFileService createFileService() => NativeFileService();
