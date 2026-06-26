/// Web 平台 PlatformSecureStorage 工厂
library;

import 'package:moodiary/platform/secure/secure_stub.dart';
import 'package:moodiary/platform/secure/web_secure_storage.dart';

PlatformSecureStorage createSecureStorage() => WebSecureStorage();
