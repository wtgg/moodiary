/// IO 平台 PlatformSecureStorage 工厂
library;

import 'package:moodiary/platform/secure/native_secure_storage.dart';
import 'package:moodiary/platform/secure/secure_stub.dart';

PlatformSecureStorage createSecureStorage() => NativeSecureStorage();
