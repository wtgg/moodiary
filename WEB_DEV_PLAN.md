# Moodiary Web 端实施计划

> 目标:在现有 moodiary Flutter 项目上新增 **moodiary-web** Web 端(浏览器端),与 Android 共用代码库,通过 WebDAV 双向同步,部署为 Docker 单镜像跑在 NAS 上,采用全新 PC 三栏 UI/UX。

## 0. 关键决策一览

| 维度 | 选定 | 理由 |
|---|---|---|
| 技术栈 | Flutter Web(同代码库) | 最大化复用 Android 业务逻辑 |
| 品牌/命名 | moodiary-web | 应用名、标题、Docker 镜像都用此名 |
| 持久化 | Hive(`hive_ce`)+ 自写 Isar 抽象层 | Isar 不支持 Web;Hive API 接近 Isar,迁移成本最低 |
| 文件系统 | IndexedDB(`idb_shim`)+ Blob URL | 浏览器原生持久化;媒体文件存 IndexedDB,显示用 Blob URL |
| 加密 | `cryptography` 包(Dart)+ 字节对齐 Android Rust 实现 | Rust 在 Web 不可用;必须保证加密协议字节级一致 |
| 路由 | 沿用 GetX(`GetMaterialApp.router`) | 最小改动,GetX Web 路由支持浏览器前进/后退 |
| 渲染器 | Canvaskit | 兼容性最好,API 完整 |
| Rust | Web 端不引入 | 加速交付,AES/分词/压缩在 Dart 端重写或简化 |
| 同步协议 | 复用 `lib/utils/webdav_util.dart`(主体 0 改动) | 内部走 `package:http`,Web 上可用 |
| 数据存储 | IndexedDB + WebDAV 双向同步 | 多设备共享同一 WebDAV 账号 |
| 凭据 | WebDAV 账号 + userKey 存 IndexedDB | 同 SharedPreferences 角色 |
| CORS | 用户在 NAS 端手动配置 | 提供部署文档示例;docker/cors-proxy 提供可选反代 |
| 多用户 | 不支持,单用户 | 与 Android 一致 |
| 部署 | Nginx 单镜像(多阶段 Dockerfile) | 静态托管,镜像 ~50MB |
| UI 设计 | 全新三栏布局 + 顶部工具栏(Notion/Obsidian 风格) | PC 端 UX,不复用移动 UI |
| 快捷键 | Ctrl+N/F/S/1/2/3、Esc 等常用键 | PC 端基本操作 |
| 上传方式 | HTML5 input[type=file] + 全屏拖拽 | 复用现有命名规范 |

## 1. 功能范围(MVP 完整版)

### 1.1 包含(完整 MVP)
- 日记 CRUD(增删改查、置顶、回收站)
- 富文本/Markdown/纯文本 三种编辑器模式
- 图片上传/查看/删除(Web 端无视频/音频录入,仅查看已同步的)
- 分类管理(树状结构)
- 标签
- 全文搜索(基础版,Dart 端分词)
- 心情、天气、位置元数据(只读,Web 不录入)
- WebDAV 设置 + 双向增量同步
- 主题(6 种传统色 + Material You)+ 亮/暗/跟随系统
- 多语言(中/英)
- 数据备份/恢复(zip 打包)
- 启动引导(firstStart)
- 密码锁(本地 IndexedDB 加密存 userKey)
- 同步加密开关(syncEncryption,字节级对齐 Android)
- 三栏 PC 布局 + 顶部工具栏 + 状态栏
- 常用快捷键
- Docker 单镜像部署 + Nginx 配置

### 1.2 不包含(后续版本)
- 本地录音(Android 专属,Web 不实现)
- 地图足迹(flutter_map 在 Web 上复杂且 PC 价值低)
- 本地 NLP / TFLite(jieba-rs WASM 化成本高)
- AI 助手(腾讯混元)API 调用(可后期加入)
- LAN 同步(LocalSend 依赖 UDP,Web 不可用)
- 多用户系统

## 2. 总体架构

### 2.1 代码组织
新增 `lib/platform/` 子树集中平台抽象,新增 `lib/pages/web/` 和 `lib/components/web/` 放 PC 专属 UI,新建 `web/`(Flutter 默认)和 `docker/` 目录。

```
moodiary/
├── lib/
│   ├── platform/                  # 新增:平台抽象层
│   │   ├── platform.dart          # 平台检测 + 服务选择门面
│   │   ├── storage/               # IsarUtil 接口 + 双实现
│   │   │   ├── isar_stub.dart     # 抽象接口定义
│   │   │   ├── isar_io.dart       # 原 IsarUtil 重命名 NativeIsarStore
│   │   │   └── isar_web.dart      # Hive 实现 WebIsarStore
│   │   ├── file/                  # PlatformFileService
│   │   │   ├── file_service_stub.dart
│   │   │   ├── file_service_io.dart
│   │   │   └── file_service_web.dart
│   │   ├── secure/                # SecureStorage(用户密钥)
│   │   │   ├── secure_stub.dart
│   │   │   ├── secure_io.dart     # 包原 flutter_secure_storage
│   │   │   └── secure_web.dart    # Web Crypto 封装
│   │   └── media/                 # 媒体压缩、缩略图(平台分支)
│   ├── pages/web/                 # 新增:PC 专属页面
│   │   ├── home_page.dart         # 三栏布局
│   │   ├── editor_page.dart       # 全屏编辑 Dialog
│   │   ├── detail_panel.dart      # 右侧详情面板
│   │   ├── settings_page.dart     # Web 适配的设置页
│   │   └── webdav_setup_page.dart # WebDAV 凭据设置
│   ├── components/web/            # 新增:Web 专属组件
│   │   ├── three_column_layout.dart
│   │   ├── web_top_bar.dart
│   │   ├── web_status_bar.dart
│   │   ├── side_navigation.dart
│   │   ├── category_tree.dart
│   │   ├── list_panel.dart
│   │   ├── detail_panel.dart
│   │   └── resizable_divider.dart
│   ├── router/
│   │   ├── app_pages.dart         # 现有(保留)
│   │   ├── app_routes.dart        # 现有(保留)
│   │   ├── web_app_pages.dart     # 新增
│   │   └── web_app_routes.dart    # 新增
│   ├── utils/
│   │   ├── web_crypto.dart        # 新增:AES-GCM + PBKDF2 (Dart 实现)
│   │   ├── web_storage.dart       # 新增:IndexedDB key-value 辅助
│   │   └── shortcuts.dart         # 新增:快捷键注册
│   ├── persistence/
│   │   └── isar.dart              # 修改:改为 re-export NativeIsarStore(保留调用方 0 改动)
│   ├── utils/
│   │   ├── file_util.dart         # 修改:内部转发到 PlatformFileService
│   │   ├── webdav_util.dart       # 主体 0 改动,只换 File I/O 部分
│   │   └── aes_util.dart          # 修改:Web 走 WebCrypto,IO 走 Rust
│   └── main.dart                  # 修改:平台分支初始化
├── tools/                         # 新增:Python 开发脚本
│   ├── gen_isar_abstract.py       # 扫描 isar.dart 生成接口骨架
│   ├── refactor_isar_calls.py     # 全局替换 IsarUtil.xxx → PlatformStorage.instance.xxx
│   ├── gen_sync_test_fixtures.py  # 生成加密测试 fixture
│   └── README.md
├── web/                           # Flutter Web(自动生成 + 自定义)
│   ├── index.html                 # 自定义启动 loader
│   └── manifest.json              # PWA(可选)
├── docker/
│   ├── Dockerfile                 # 多阶段构建
│   ├── nginx.conf                 # 静态托管 + 缓存 + gzip
│   └── docker-compose.yml         # 单服务
├── docs/
│   └── web-deployment.md          # WebDAV CORS 配置说明
└── pubspec.yaml                   # 修改:新增 Web 依赖
```

### 2.2 平台条件编译
使用 `dart.library.io` / `dart.library.js_interop`(Flutter 3.32+ 推荐)做条件 import:
```dart
import 'storage/isar_stub.dart'
  if (dart.library.io) 'storage/isar_io.dart'
  if (dart.library.js_interop) 'storage/isar_web.dart';
```
业务代码运行时用 `kIsWeb`(Flutter Foundation 提供)。

### 2.3 main.dart 改造
```dart
Future<void> _initSystem() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PrefUtil.initPref();
  await PlatformStorage.instance.init();           // 替代 IsarUtil().initIsar()
  await PlatformSecureStorage.instance.init();
  await HiveUtil().initHive();
  if (!kIsWeb) await RustLib.init();               // Web 跳过
  await PlatformFileService.instance.init();
  WebDavUtil().initWebDav();
  await ThemeUtil().buildTheme();
  if (!kIsWeb) fvp.registerWith();
}

class Moodiary extends StatelessWidget {
  Widget build(BuildContext context) {
    return GetMaterialApp.router(
      getPages: kIsWeb ? WebAppPages.routes : AppPages.routes,
      initialRoute: kIsWeb ? '/' : _initialRoute(),
      // ... 保留其他配置
    );
  }
}
```

## 3. 持久化层(关键路径)

### 3.1 设计:接口 + 双实现
`IsarUtil` 是平台抽象的最大瓶颈(100+ API)。采用 **方案 A:接口 + 工厂门面**。

```dart
// lib/platform/storage/isar_stub.dart
abstract class IsarStore {
  Future<void> init();
  Future<void> close();

  // Diary CRUD(对照 lib/persistence/isar.dart)
  Future<List<Diary>> getAllDiaries({bool showDeleted = false});
  Future<Diary?> getDiaryById(int id);
  Future<Diary?> getDiaryByUuid(String uuid);
  Future<int> upsertDiary(Diary diary);    // 内部触发同步
  Future<void> deleteDiary(Diary diary);
  Stream<List<Diary>> watchAllDiaries();

  // Category / Font / SyncRecord
  Future<List<Category>> getAllCategories();
  Future<int> upsertCategory(Category c);
  Future<List<Font>> getAllFonts();
  // ... 其余 80+ 方法按原 IsarUtil 一一映射

  // 迁移
  Future<void> dataMigration();
}

class PlatformStorage {
  static late final IsarStore instance;
  static Future<void> init() async {
    instance = await createIsarStore();
  }
}
```

### 3.2 Web 实现技术
- **存储引擎**:`hive_ce` + `hive_ce_flutter`,Web 端用 IndexedDB 后端
- **主键**:Web 实现强制使用业务主键 UUID(`Diary.id`),把 `isarId` 当计算字段
- **查询**:`where().equalTo().findAll()` → `box.values.where((e) => e.xxx == y).toList()`
- **全文搜索**:Dart 端 `String.contains`,分词用简易切分(不带 jieba)
- **事务**:Hive `box.put` 原子化

### 3.3 迁移步骤
1. **P0**:`tools/gen_isar_abstract.py` 扫描 `lib/persistence/isar.dart`,自动生成 `isar_stub.dart` 抽象接口(只列方法签名,无实现)
2. **P0**:把 `isar.dart` 改名为 `isar_io.dart`(包内类改名为 `NativeIsarStore implements IsarStore`)
3. **P0**:`lib/persistence/isar.dart` 改为薄 re-export 层:`export '../platform/storage/isar_stub.dart' show IsarStore, PlatformStorage;`
4. **P0**:`tools/refactor_isar_calls.py` 全局替换 `IsarUtil.xxx` → `PlatformStorage.instance.xxx`(或保留 `IsarUtil` 别名,直接转发到 `PlatformStorage.instance`)
5. **P1**:`isar_web.dart` 用 Hive 实现 `WebIsarStore implements IsarStore`
6. **P1**:`isar_stub.dart` 加 `createIsarStore()` 工厂,用条件 import 选择实现

### 3.4 决策点(必须人工判断)
- `IsarUtil` 中有部分方法在 Web 端可能调用频次为 0(如 `mergeToV2_7_4` 的 jieba 触发)。MVP 阶段只实现 `getAllDiaries / getDiaryById / upsertDiary / deleteDiary / watchAllDiaries / getAllCategories / upsertCategory / deleteCategory / getAllFonts` 等核心 20 个 API,其余抛 `UnsupportedError('P2')`。
- 所有调用方在 MVP 完成后 grep + review,补全缺失 API。

## 4. 文件系统抽象

### 4.1 PlatformFileService 接口
```dart
abstract class PlatformFileService {
  static late final PlatformFileService instance;
  Future<void> init();

  /// 原 FileUtil.getRealPath 对应物
  /// - IO:返回绝对路径
  /// - Web:返回 `blob:http://...` URL,数据存 IndexedDB
  Future<String> resolveMediaPath(String relativePath);

  Future<Uint8List> readBytes(String relativePath);
  Future<void> writeBytes(String relativePath, Uint8List bytes, {String? mime});
  Future<void> deleteFile(String relativePath);
  Future<List<String>> listFiles(String dir);
  Future<bool> exists(String relativePath);
}
```

### 4.2 Web 实现
- **存储**:`idb_shim` 库
- **结构**:`IndexedDB: moodiary_files → ObjectStore: media`(key=相对路径,value={bytes, mime, size, createdAt})
- **Blob URL 缓存**:`Map<String, String>(path → blobUrl)`,LRU 防止内存泄漏
- **大文件**:>10MB 视频即时 `createObjectURL`,不缓存

### 4.3 IO 实现
直接 `dart:io File` 操作。`resolveMediaPath` 返回 `path_provider` 文档目录 + 相对路径。

### 4.4 调用方改动
- `FileUtil.getRealPath` 保留签名,内部转发到 `PlatformFileService.instance.resolveMediaPath`
- 所有 `File(path)` → 改为 `await readBytes(path)`,UI 用 `Image.network(blobUrl)` 或 `Image.memory(bytes)`

## 5. WebDAV 同步适配

### 5.1 结论:`webdav_util.dart` 主体 0 改动
`webdav_client` 内部走 `package:http`,Web 上 XHR 可用。只换底层 File I/O。

### 5.2 必须改的点
- `convertDiaryToUpload` / `_uploadDiary` 中:`File(path).openRead()` → `Stream<List<int>>.fromIterable([await PlatformFileService.instance.readBytes(path)])`
- 媒体上传前:`await PlatformFileService.instance.readBytes(name)` 拿到 Uint8List
- 媒体下载后:用 `PlatformFileService.instance.writeBytes()` 存 IndexedDB

### 5.3 加密对齐
- 复用 `lib/utils/aes_util.dart` 的协议(`PBKDF2-HMAC-SHA256, 100k 迭代, 32 字节 key + AES-256-GCM, nonce 12 字节前缀, salt=diaryId`)
- Web 端用 `cryptography` 包实现**字节级一致**的 `deriveKey/encrypt/decrypt`
- **MVP 关键测试**:`tools/gen_sync_test_fixtures.py` 用 Android 端 AES 加密一段文本 → base64 → 写到 fixture → Web 端解密 → 断言相等

### 5.4 凭据存储
- WebDAV URL/账号/密码 + userKey → IndexedDB key: `webdav_creds`
- **首次设置**:Web Settings 页输入;**首次加密**:要求 Android 端先设置 userKey,Web 端只读取不生成

## 6. 加密实现细节(Web 端)

### 6.1 关键参考:`rust/src/api/aes.rs`
```rust
pub fn derive_key(salt: String, user_key: String) -> Vec<u8> {
  // PBKDF2-HMAC-SHA256, 100_000 iterations, 32 bytes output
  pbkdf2::derive_key(...)
}
pub fn encrypt(key: Vec<u8>, data: Vec<u8>) -> Vec<u8> {
  // AES-256-GCM, nonce = 12 random bytes prepended to ciphertext
  // returns: [nonce(12) | ciphertext | mac(16)]
}
```

### 6.2 Dart 实现(`lib/utils/web_crypto.dart`)
```dart
class WebCrypto {
  static Future<Uint8List> deriveKey(String salt, String userKey) async {
    final pbkdf2 = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 100000, bits: 256);
    final saltBytes = utf8.encode(salt);
    final secretKey = await pbkdf2.deriveKey(secretKey: SecretKey(utf8.encode(userKey)), nonce: saltBytes);
    return Uint8List.fromList(await secretKey.extractBytes());
  }

  static Future<Uint8List> encrypt(Uint8List key, Uint8List data) async {
    final nonce = Random.secure().nextBytes(12);
    final aes = AesGcm.with256bits();
    final box = await aes.encrypt(data, secretKey: SecretKey(key), nonce: nonce);
    final ciphertext = box.cipherText;
    final mac = box.mac.bytes;
    return Uint8List.fromList([...nonce, ...ciphertext, ...mac]);
  }

  static Future<Uint8List> decrypt(Uint8List key, Uint8List encrypted) async {
    final nonce = encrypted.sublist(0, 12);
    final mac = encrypted.sublist(encrypted.length - 16);
    final ciphertext = encrypted.sublist(12, encrypted.length - 16);
    final aes = AesGcm.with256bits();
    final cleartext = await aes.decrypt(SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)), secretKey: SecretKey(key));
    return Uint8List.fromList(cleartext);
  }
}
```

### 6.3 aes_util.dart 改造
```dart
class AesUtil {
  static Future<Uint8List> deriveKey({required String salt, required String userKey}) async {
    if (kIsWeb) return await WebCrypto.deriveKey(salt, userKey);
    return await AesEncryption.deriveKey(salt: salt, userKey: userKey);  // Rust
  }
  static Future<Uint8List> encrypt({required Uint8List key, required String data}) async {
    if (kIsWeb) return await WebCrypto.encrypt(key, utf8.encode(data));
    return await AesEncryption.encrypt(key: key, data: utf8.encode(data));  // Rust
  }
  static Future<String> decrypt({required Uint8List key, required Uint8List encryptedData}) async {
    if (kIsWeb) return utf8.decode(await WebCrypto.decrypt(key, encryptedData));
    return utf8.decode(await AesEncryption.decrypt(key: key, encryptedData: encryptedData));  // Rust
  }
  // ... 保持其他方法签名
}
```

## 7. UI 设计(全新 PC 三栏)

### 7.1 布局
```
┌────────────────────────────────────────────────────────────┐
│ TopBar:Moodiary Logo | 搜索框 | 视图切换 | 同步状态 | 菜单  │  48px
├─────────┬─────────────────┬──────────────────────────────┤
│SideNav  │ ListPanel       │ DetailPanel                  │
│ 64px    │ 280-400px 拖拽  │ 剩余宽度                     │
│         │                 │                              │
│ 📅 日记 │ • 日记卡片      │ • 标题/日期                  │
│ 🔍 搜索 │ • 分类分组      │ • 富文本/Markdown 渲染       │
│ 🏷 分类 │ • 多选操作      │ • 媒体缩略图网格             │
│ ⚙ 设置  │ • 拖拽排序      │ • 元数据(心情/天气/标签)    │
│ 🗑 回收 │                 │                              │
│         │                 │                              │
├─────────┴─────────────────┴──────────────────────────────┤
│ StatusBar:同步时间 | 总条数 | 主题切换 | 网络状态            │  24px
└────────────────────────────────────────────────────────────┘
```

### 7.2 关键组件

**`ThreeColumnLayout`**:
- `Row` + `ResizablePanel`(基于 `LayoutBuilder` + `GestureDetector` 拖拽分割条)
- 侧栏宽度持久化 PrefUtil(`web_side_width`,默认 280)
- 中栏宽度同理(`web_list_width`,默认 320)
- 断点 < 900px 自动折叠为单栏(平板响应式)

**`WebTopBar`**:
- 左侧:Logo + 应用名
- 中间:`SearchField`(`Ctrl+F` 聚焦,300ms debounce)
- 右侧:视图切换(`Ctrl+1/2/3` 列表/日历/画廊)、主题切换、同步状态 IconButton(转圈 + tooltip 时间)、用户菜单

**`SideNav`**(`SidePanel`):
- 分类树(`CategoryTree`):支持右键新建/重命名/删除
- 固定入口:全部日记、草稿、废纸篓、设置

**`ListPanel`**:
- `ListView.builder` 卡片式条目(日期、标题、首图缩略图、标签)
- 多选 + 批量操作(删除、移动分类)
- 顶部日期分组 header(粘性)
- 拖拽排序

**`DetailPanel`**:
- 阅读模式(默认)/ 编辑模式(`Ctrl+E` 切换)
- 富文本用 `flutter_quill`(Web 端官方支持)
- Markdown 用 `flutter_markdown`
- 媒体网格:`GridView` + 点击放大 `Dialog`
- 元数据:心情/天气/位置/标签(只读,Web 不录入)

### 7.3 复用与重写边界

| 页面 | 处理方式 |
|---|---|
| Web Home | **重写**(`pages/web/home_page.dart`) |
| Web Editor | **重写**(`pages/web/editor_page.dart`,Dialog 全屏) |
| Web Detail | **重写**(`pages/web/detail_panel.dart`) |
| Settings | **复用** 主体,Web 端隐藏地图/录音等不适用项 |
| WebDAV 设置 | **复用** + 加 IndexedDB 存储适配 |
| Backup/Restore | **复用** |
| Category 管理 | **复用**,Dialog 模式弹窗 |
| Lock / Start | **跳过**(Web 单用户,首启直接进) |
| AI Assistant | **MVP 暂不实现** |
| Map / Footprint | **MVP 暂不实现** |
| Lab / Recorder | **MVP 暂不实现** |

### 7.4 主题与配色
- 沿用 `ThemeUtil` 6 种传统色 + Material You(`dynamic_color`)
- 字体:`Inter` + 中文回退到 `PingFang SC` / `Microsoft YaHei`
- 复用 `assets/fonts/qweather-icons.ttf`

## 8. 媒体上传流程

### 8.1 上传链路
```
[用户拖拽文件 / 点击按钮]
  → HTML5 input[type=file] / DragEvent
  → web.File 读取为 ArrayBuffer
  → Uint8List
  → (图片)image 包压缩(Web WASM 后端)
  → 命名:image-{uuid}.jpg / video-{uuid}.mp4
  → IndexedDB.writeBytes(path, bytes)
  → Diary.upsert → IsarStore 记录
  → 触发 WebDavUtil.uploadDiary
  → WebDAV put(media 字节)
```

### 8.2 关键实现
- **HTML5 File 读取**:`package:web` + `web.File` API
- **图片压缩**:`image` 包,Web 端走 WASM 后端
- **视频**:直接存原始 Blob,不压缩;>100MB 弹确认
- **缩略图**:
  - 图片:`image` 包生成 256x256 JPEG
  - 视频:Web 上无 `fc_native_video_thumbnail` → 用 `<video>` + canvas 截帧(`currentTime=1.0` + `drawImage`)
  - 命名沿用 `thumbnail-{uuid36}.jpeg`
- **显示**:`Image.network(blobUrl)` 或 `Image.memory(bytes)`
- **拖拽上传**:全屏监听 `dragover` / `drop`,落到 ListPanel 或 DetailPanel 高亮投放区

## 9. 路由改造

### 9.1 双 AppPages
```dart
// lib/router/web_app_routes.dart
abstract class WebAppRoutes {
  static const home = '/';
  static const editor = '/editor';
  static const detail = '/detail/:id';
  static const settings = '/settings';
  static const webdav = '/webdav-setup';
  static const search = '/search';
  static const category = '/category';
}

// lib/router/web_app_pages.dart
class WebAppPages {
  static final routes = [
    GetPage(name: '/', page: () => const WebHomePage()),
    GetPage(name: '/editor', page: () => const WebEditorPage()),
    GetPage(name: '/detail/:id', page: () => const WebDetailPanel()),
    GetPage(name: '/settings', page: () => const SettingsPage()),
    // ...
  ];
}
```

### 9.2 URL 策略
启用 `usePathUrlStrategy()`(来自 `url_strategy` 包),URL 干净(`/editor/abc-uuid`),不带 `#`。

### 9.3 入口选择
```dart
getPages: kIsWeb ? WebAppPages.routes : AppPages.routes,
initialRoute: kIsWeb ? '/' : _initialRoute(),
```

## 10. 快捷键

```dart
// lib/utils/shortcuts.dart
class WebShortcuts {
  static Map<ShortcutActivator, Intent> get bindings => {
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyN): const NewDiaryIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyF): const SearchIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyS): const SaveIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyE): const EditIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit1): const ViewListIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit2): const ViewCalendarIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit3): const ViewGalleryIntent(),
    LogicalKeySet(LogicalKeyboardKey.escape): const BackIntent(),
  };
}
```
注册到 `WebHomePage` 的 `Shortcuts` widget。

## 11. Docker 部署

### 11.1 Dockerfile(多阶段)
```dockerfile
# 阶段 1:Flutter 构建
FROM ghcr.io/cirruslabs/flutter:3.32.0 AS build
WORKDIR /app
COPY pubspec.* ./
RUN flutter pub get
COPY . .
RUN flutter build web --release --web-renderer canvaskit

# 阶段 2:Nginx
FROM nginx:1.27-alpine
COPY --from=build /app/build/web /usr/share/nginx/html
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -q --spider http://localhost/ || exit 1
```

### 11.2 nginx.conf 关键配置
- SPA fallback (`try_files $uri $uri/ /index.html`)
- 静态资源缓存(`\.(wasm|js|css|woff2?)$` → `expires 1y; Cache-Control: public, immutable`)
- gzip(`text/css application/javascript application/wasm application/json image/svg+xml`)
- 安全头(`X-Content-Type-Options nosniff`、`X-Frame-Options SAMEORIGIN`、`Referrer-Policy strict-origin-when-cross-origin`)
- **注意:WebDAV CORS 由用户 NAS 端配置**(详见 `docs/web-deployment.md`)

### 11.3 docker-compose.yml
```yaml
services:
  moodiary-web:
    build: .
    ports:
      - "8080:80"
    restart: unless-stopped
    container_name: moodiary-web
```

### 11.4 镜像大小预估
Flutter build/web 约 15-25MB + Alpine + Nginx ≈ **50MB**。

### 11.5 自定义 `web/index.html`
- 自定义启动 loader(Logo + 进度动画)
- 解决 Flutter Web 冷启动白屏问题(1-3s)

## 12. 实施顺序(8 阶段)

| 阶段 | 目标 | 关键产出 | 工时 | 验证 |
|---|---|---|---|---|
| **P0 — 脚手架** | 准备 + 抽象接口生成 | `flutter build web` 成功;PlatformStorage 抽象接口生成 | 3h | build 成功 |
| **P1 — 持久化抽象** | Isar 抽象 + Web Hive 实现 + 文件系统抽象 | Web 端能 CRUD Diary(无同步) | 8h | 单测 + 手测 |
| **P2 — WebDAV 同步** | 复用 webdav_util + IndexedDB 凭据 + 加密对齐 | 与 Android 端双向同步成功 | 8h | 端到端 |
| **P3 — 三栏 UI 框架** | ThreeColumnLayout + TopBar + SideNav + ListPanel | 三栏显示 + 拖拽调整宽度 | 4h | `flutter run -d chrome` |
| **P4 — 编辑器 + 详情** | Web Editor + Detail Panel + 富文本/Markdown 渲染 | 编辑保存刷新仍在 | 4h | 手测 |
| **P5 — 媒体上传** | 图片上传 + 缩略图 + Blob URL 显示 | 上传图片后详情显示 | 4h | 手测 |
| **P6 — 设置 + 主题 + i18n** | 主题切换 + 中英切换 + WebDAV 设置页 | 三种主题切换 + 中英文 | 3h | 手测 |
| **P7 — 快捷键 + 性能优化** | 常用快捷键 + 虚拟滚动 + lazy load | Ctrl+N 等快捷键工作;1000 条 < 2s | 3h | 性能基准 |
| **P8 — Docker 化 + 文档** | Dockerfile + nginx.conf + 部署文档 | `docker run` 起服务 | 3h | 浏览器访问 |

**总计:40 小时(MVP 完整版)**

### 12.1 阶段依赖
```
P0 → P1 → P2 ─┬─→ P3 → P4 → P5
              ↓
              ├─→ P6(可与 P3-P5 部分并行)
              └─→ P7(最后)
                       ↓
                      P8
```

### 12.2 用户验收检查点
每个阶段结束,展示可工作的 demo 给用户验证。

## 13. 验证方法

### 13.1 单元测试
- `test/platform/storage/web_isar_store_test.dart`:用 `idb_shim.memory` mock 测核心 20 个 API
- `test/platform/file/web_file_service_test.dart`:读写 + Blob URL 缓存
- `test/utils/web_crypto_test.dart`:与 Android 加密 fixture 字节对比(关键!)

### 13.2 端到端验证(关键)
- **准备**:WebDAV 测试服务器(`docker run -d -p 8081:8080 bytemark/webdav`)
- **步骤**:
  1. Android 端设置 WebDAV 指向 `http://host.docker.internal:8081`
  2. Android 创建 3 条日记(文本 + 富文本 + 含 1 张图片)
  3. 触发同步,确认 WebDAV 服务端有对应文件
  4. Web 端 `flutter run -d chrome`,设置同一 WebDAV 凭据 + userKey
  5. Web 端 Pull → 看到 3 条日记 + 图片
  6. Web 端修改第 2 条 → Push
  7. Android 端 Pull → 看到修改
  8. 反向:Android 新建 1 条 → Web Pull → 看到
- **断言**:Diary JSON 字段全等 + 图片字节 SHA256 完全一致

### 13.3 性能基准
- 1000 条日记加载时间 < 2s
- 单条含 5 张图的富文本渲染 < 500ms
- 100MB 视频上传 < 30s
- WebDAV 增量同步 50 条 < 10s
- IndexedDB 写一条 5MB 图片 < 200ms
- 首屏加载(冷)< 3s,(热)< 500ms

### 13.4 浏览器兼容
- Chrome / Edge 110+
- Safari 16+
- Firefox 110+

## 14. 风险点与缓解

| # | 风险 | 影响 | 概率 | 缓解措施 |
|---|---|---|---|---|
| **R1** | Isar 抽象层工期超预期(100+ API) | 全项目延期 | 高 | 1) P0 用 Python AST 扫描生成接口骨架;2) MVP 只覆盖 20 个核心 API,其余抛 `UnsupportedError('P2')`;3) 调用方 grep + review 后补全 |
| **R2** | WebDAV CORS 配置 | Web 无法 PUT/GET | 高 | 1) `docs/web-deployment.md` 详细说明群晖/威联通/Nginx 反代配置;2) `docker/cors-proxy/Caddyfile` 一键反代示例;3) WebDavUtil 失败时友好提示 |
| **R3** | AES 加密字节不一致(Android 用 Rust,Web 用 Dart) | 同步数据解密失败 | 中 | 1) `tools/gen_sync_test_fixtures.py` 生成跨平台 fixture;2) P2 阶段必须 100% 通过此测试;3) 如失败,review Rust AES 代码细节(密钥派生参数、nonce 长度、tag 顺序) |
| **R4** | IndexedDB 容量限制 | 数据丢失 | 中 | 1) 媒体 >100MB 弹确认;2) `navigator.storage.estimate()` 配额检测;3) 文档说明定期 WebDAV 备份 |
| **R5** | flutter_quill Web 端 bug(IME、复制粘贴) | 编辑器体验差 | 中 | 1) P4 预留调试时间;2) Plan B:Web 端用 `flutter_markdown` + 简单工具栏(只支持 Markdown) |
| **R6** | Hive 查询语义与 Isar `QueryBuilder` 不完全等价 | 数据查询结果不一致 | 中 | 1) 在 `WebIsarStore` 内部用 Dart `where().toList()` 封装;2) 单测覆盖所有查询路径;3) 端到端验证 |

## 15. 关键文件清单

### 15.1 新建(35+ 个)
- `lib/platform/platform.dart`
- `lib/platform/storage/isar_stub.dart`、`isar_io.dart`、`isar_web.dart`
- `lib/platform/file/file_service_stub.dart`、`file_service_io.dart`、`file_service_web.dart`
- `lib/platform/secure/secure_stub.dart`、`secure_io.dart`、`secure_web.dart`
- `lib/pages/web/home_page.dart`、`editor_page.dart`、`detail_panel.dart`、`settings_page.dart`、`webdav_setup_page.dart`、`search_page.dart`
- `lib/components/web/three_column_layout.dart`、`web_top_bar.dart`、`web_status_bar.dart`、`side_navigation.dart`、`category_tree.dart`、`list_panel.dart`、`detail_panel.dart`、`resizable_divider.dart`
- `lib/router/web_app_pages.dart`、`web_app_routes.dart`
- `lib/utils/web_crypto.dart`、`web_storage.dart`、`shortcuts.dart`
- `web/index.html`(自定义启动 loader)、`web/manifest.json`
- `docker/Dockerfile`、`docker/nginx.conf`、`docker/docker-compose.yml`
- `docs/web-deployment.md`
- `tools/gen_isar_abstract.py`、`refactor_isar_calls.py`、`gen_sync_test_fixtures.py`、`README.md`

### 15.2 修改
- `pubspec.yaml`:新增 `hive_ce`、`cryptography`、`package:web`、`idb_shim`、`url_strategy`、`image`;保留 `isar` 但用条件 import 隔离
- `lib/main.dart`:平台分支初始化 + 路由选择
- `lib/persistence/isar.dart`:改为 re-export 层
- `lib/utils/file_util.dart`:内部转发到 PlatformFileService
- `lib/utils/aes_util.dart`:kIsWeb 分支(Rust vs WebCrypto)
- `lib/utils/webdav_util.dart`:替换 File I/O 部分(主体保留)
- `lib/utils/theme_util.dart`:保持(Web 兼容)
- `.gitignore`:加 `.dart_tool/`、`build/web/` 等

### 15.3 删除
- 无强制删除;`isar.dart` 通过 re-export 兼容

## 16. 后续工作(P2+)

MVP 完成后,后续可分阶段补齐:
- **P2-A**:AI 助手(腾讯混元 SSE 流式调用)
- **P2-B**:地图足迹(flutter_map Web 适配)
- **P2-C**:本地录音(Web `getUserMedia` + MediaRecorder)
- **P2-D**:NLP / TFLite(jieba-rs WASM 化)
- **P2-E**:PWA 离线模式
- **P2-F**:多用户系统(若 NAS 部署有需要)

## 17. 数据安全与隐私

按用户要求:
- **不提交私人数据**:日记内容、WebDAV 凭据、用户密钥、所有媒体文件均不进入 Git
- `.gitignore` 加:个人配置文件、测试 fixture 中的真实数据、构建产物
- 测试 fixture 用合成数据(随机生成的文本/图片),不用真实日记
- 部署文档明确提醒:WebDAV 凭据仅存浏览器本地,不在服务端持久化

## 18. 开发流程规范(用户新增)

### 18.1 分支策略
- 在当前 develop 分支上新建 **`web`** 分支作为长期开发分支
- 计划文件 `/.mimocode/plans/1782472989420-nimble-harbor.md` 同时复制一份到**项目根目录**(便于在编辑器/IDE 中快速查看),命名为 `WEB_DEV_PLAN.md`
- 所有 Web 端开发工作都在 `web` 分支上进行

### 18.2 每次提交前必做
1. **修改代码**
2. **运行测试**(`flutter test` 或针对改动的单测)
3. **代码格式化**(`dart format .`)
4. **静态分析**(`flutter analyze` 或 `dart analyze`)
5. 全部通过后才提交
6. 提交信息规范:见 §19

### 18.3 提交粒度
- 每个 P 阶段(子步骤)一个 commit,粒度适中
- 提交前自查:
  - 不包含私人数据(日记、凭据、媒体、测试 fixture 中的真实数据)
  - 不包含构建产物(`build/`、`.dart_tool/`、`web/pkg/` 等)
  - 不包含临时调试代码
  - `.gitignore` 已正确配置(见 §20)

## 19. 提交信息规范

按全局 CLAUDE.md 规则 5/6:
- **标题** ≤ 50 字符,祈使语气
- **标题与正文空一行**
- **正文说明"为什么"和"改了什么"**(不只是 what)

格式:
```
<type>(<scope>): <subject>

<body>

阶段: P<N>
测试: <如何测>
```

示例:
```
feat(web): P0 脚手架 - 生成 Isar 抽象接口骨架

- 用 Python AST 扫描 lib/persistence/isar.dart 生成 isar_stub.dart
- 把 isar.dart 重命名为 isar_io.dart 包内类改名为 NativeIsarStore
- 新增 isar.dart re-export 层保持调用方 0 改动
- 添加 platform/ 目录到 .gitignore 部分条目

阶段: P0
测试: flutter build web --release 成功;flutter analyze 无错误
```

type 取值:`feat` / `fix` / `refactor` / `test` / `docs` / `chore` / `style`
scope 取值:`web` / `platform` / `crypto` / `ui` / `sync` / `docker` / `tools`

## 20. .gitignore 补充

在现有 `.gitignore` 中追加:
```
# Web 构建产物
build/web/
build/web.wasm
build/web.canvaskit/
build/web.canvaskit/
build/web.service_worker.js

# Flutter Web 临时文件
.packages
pubspec.lock

# Rust 输出
rust/target/
rust_builder/target/

# 个人配置(开发期间可能误生成)
.env
.env.local
*.local

# Python 工具脚本输出
tools/__pycache__/
tools/*.pyc
tools/.venv/
```

## 21. 计划文件副本

- **主计划**:`/.mimocode/plans/1782472989420-nimble-harbor.md`(本文件,系统要求位置)
- **副本**:`/WEB_DEV_PLAN.md`(项目根,便于阅读,会进入版本控制)

---

**计划制定完毕,等待用户批准开始实施。**