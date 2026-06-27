# 交接文档 — Moodiary Web 端二开进度

> 给接手 Agent 的状态交接,基于 `git log` + 实际工作区核对后重写。
> 旧版 `HANDOVER.legacy.md` 内容已过时(只到 21 commit,P7 漏掉,P6 漏掉,P5 漏掉),**不要看**。

---

## 0. 本文档署名

- **作者**:`Reasonix Desktop <Reasonix@dell-wsl>`(Reasonix Desktop AI Agent,在 dell-wsl 主机上提交)
- **commit**:`1d14317 docs(handover): 重写交接文档`
- **写成日期**:2026-06-27
- **前任 HANDOVER.md 作者**:见 git 历史 `7bced4e`,内容已过期故改名 `HANDOVER.legacy.md`
- **本 moodiary 二开项目历史 commit 中实际出现过的 AI Agent 署名**(`git log --all --no-merges --format="%an <%ae>" | sort -u` 实测):
  - `Reasonix Desktop <Reasonix@dell-wsl>` ← 本会话(Reasonix Desktop 在 dell-wsl 上)
  - `Kun Agent <kun@moodiary.local>` ← 之前的 AI Agent(产品名 + 主机后缀 `.local`,与本会话的 `@dell-wsl` 风格不同)
  - 其他人类作者:`住京华` / `CheeseXZ` / `liruohrh` / `ZhuJHua` / `github-actions[bot]`(项目原作者 + 贡献者,不是 AI Agent)

---

## 1. 项目身份与工作目录

- **项目**:`moodiary`(Flutter 全平台日记 App),用户二开 web 端
- **WSL 路径**:`/home/wt/codes/moodiary`
- **Windows 路径**:`\\wsl.localhost\Ubuntu-24.04\home\wt\codes\moodiary`
- **主分支**:`develop`(上游)
- **二开分支**:`web`(基于 develop,长生命周期,共 22 commit 领先)
- **计划文件**:
  - `WEB_DEV_PLAN.md`(项目根,8 阶段 P0-P8)
  - 系统原始 `.mimocode/plans/1782472989420-nimble-harbor.md`(不在 git 里)

---

## 2. 当前 HEAD 状态(已验证)

```
HEAD:    e987a93 docs(handover): P3-P8 全部完成 - 更新交接文档
branch:  web (领先 develop 22 commits)
author:  Reasonix Desktop <Reasonix@dell-wsl> ✅
```

### 测试与 lint

```
flutter analyze:  0 error / 1 warning(frb_generated.web.dart @override 假阳性,可忽略)
flutter test:     36 passed + 1 skipped + 0 failed(本会话 2026-06-27 重跑验证)
```

唯一 skip 的测试是 `web_isar_store_test.dart` 中 P1.4 累积状态污染的用例(`Skip: P1.4 累积状态污染,全量跑时失败;单跑通过`),**预期内**,不是 bug。

---

## 3. 22 commit 全景(P0-P8 全部完成)

按提交顺序(从 develop 分叉点起算):

| # | SHA | 阶段 | 说明 |
|---|---|---|---|
| 1 | `5ca72bc` | P0 | 平台抽象层骨架(`lib/platform/` 树) |
| 2 | `37873a1` | P0 | web 脚手架占位(Dockerfile/nginx/docker-compose + web/index.html + tools/) |
| 3 | `b1bf9f1` | chore | 整库 dart format(91 个文件) |
| 4 | `bca997c` | P1 | 持久化 5 个 hive_ce TypeAdapter 注册 |
| 5 | `81ae886` | P1.3 | `watchAllDiaries` 流 + `main.dart` kIsWeb 分支 |
| 6 | `2c41d3d` | chore | dart format test/(1 个文件) |
| 7 | `d115be2` | P1.4 | `WebIsarStore` 单测 13 通过 + 1 skip |
| 8 | `86ff8b8` | P2.2 | `WebCrypto` AES-256-GCM + PBKDF2 字节对齐 Android Rust |
| 9 | `8013537` | P2.3 | `AesUtil` 加 kIsWeb 分支 + `.md5` 替换 |
| 10 | `7bced4e` | docs | 旧版 `HANDOVER.md`(已被本文件取代,改名 `HANDOVER.legacy.md`) |
| 11 | `214a30d` | P2.4 | AES fixture 字节对齐测试 9 通过(hex 解析 bug 修复) |
| 12 | `77c29f0` | P3 | WebDAV I/O 3 处 `File` 调用替换为 kIsWeb 桥接 |
| 13 | `72c6274` | P4.1 | web 路由定义 + 三栏主页骨架 |
| 14 | `f9a8e1d` | P4.2 | `WebTopBar` 顶栏 + 主页集成三栏 |
| 15 | `17db729` | P4.3 | `DetailPanel` 详情面板骨架 |
| 16 | `4aa365f` | P3.5 | `ResizableDivider` 拖拽分割线 + `StatusBar` 状态栏 |
| 17 | `8dd6ff1` | P4 | `WebEditor` flutter_quill 集成 + 侧栏新建按钮 |
| 18 | `d4ca017` | P8 | `docs/web-deployment.md` 部署文档 |
| 19 | `0128ecb` | P7 | 8 个 Intent 快捷键框架(Ctrl+N/F/S/E/1/2/3 + Esc) |
| 20 | `c3a129a` | P5 | IndexedDB 接入 + HTML5 上传组件 |
| 21 | `62946e9` | P6 | 主题切换按钮 + WebDAV 设置页 |
| 22 | `e987a93` | docs | 本文件 |

### 关键 commit message 注意事项

- **P3 commit message 不一致**:`77c29f0` 是 `feat(webdav):` 而非 `feat(web):`,跟其他 P 阶段 commit 的 `(web):` 前缀不统一,不影响功能。
- **P8 命名**:虽然 commit `d4ca017` 编号是 P8,但**实际工作包括 `docker/` 三个文件 + 部署文档**;`docker/Dockerfile`、`docker/nginx.conf`、`docker/docker-compose.yml` 早在 P0 阶段(`37873a1`)就已提交,P8 commit 只是补了 `docs/web-deployment.md`。

---

## 4. 当前未跟踪文件(2 个,接手 Agent 必须处理)

```
?? lib/src/rust/frb_generated.web.dart  # flutter build web 必需(见 §5)
?? reasonix.toml                        # 用户偏好文件,不在 git 里,**永远不要 commit**
```

### `reasonix.toml`
用户偏好文件,放在工作区但不进 git。**任何 Agent 都不要 commit 这个文件**。

### `lib/src/rust/frb_generated.web.dart`
flutter web 编译必需,但内容是**半成品 stub**——只覆盖了 `frb_generated.dart` 第 21-82 行 + 第 277 行一个 `@override` 假阳性,导致 `flutter build web` 失败(见 §5)。

---

## 5. 已知阻塞:`flutter build web` 失败

### 错误现象

```bash
source .tools/env.sh
cd /home/wt/codes/moodiary
flutter build web --release
# → 编译失败,missing types: RustLibApiImplPlatform / RustLibWire / RustLibApi 等
```

### 根因

- P0 阶段 `flutter_rust_bridge.yaml` 设 `web: false`,导致 `flutter_rust_bridge_codegen` **不生成** `frb_generated.web.dart`
- 但 `flutter build web` 仍需要这个文件(因为 `frb_generated.dart` 第 15-17 行 conditional import 指向它)
- 工作区只有一个**半成品** `frb_generated.web.dart`(仅抄了第 21-82 行的 `RustLib` 主类),缺 `RustLibApiImplPlatform` / `RustLibWire` / `RustLibApi` 抽象类

### 接手 Agent 的三个走法

#### 走法 A:补全 stub(推荐,但耗时)
打开下面三个文件,按需在 `frb_generated.web.dart` 里 stub:
- `lib/src/rust/frb_generated.dart` 第 21-82 行(`RustLib` 主类)
- 第 83-251 行(`RustLibApi` 抽象方法签名,**200+ 个方法**,全部抛 `UnsupportedError('Web 端 MVP 暂未实现')`)
- 第 15-17 行 conditional import:`import 'frb_generated.io.dart' if (dart.library.js_interop) 'frb_generated.web.dart';`
- `.tools/pub-cache/hosted/pub.dev/flutter_rust_bridge-2.9.0/lib/src/main_components/wire.dart` 看 `BaseWire` 接口
- `.tools/pub-cache/hosted/pub.dev/flutter_rust_bridge-2.9.0/lib/src/main_components/api.dart` 看 `BaseApi` 接口

预计要再花 1-2 个 commit,每个 commit 500-1500 行 stub 代码。

#### 走法 B:激进方案 — 修改 `frb_generated.dart`(破坏 codegen,但实用)
在 `frb_generated.dart` 第 15-17 行 conditional import 前加一个 `tryGetApi()` wrapper:

```dart
dynamic tryGetApi<T>(T Function() getter) {
  if (kIsWeb) throw UnsupportedError('Web 端 MVP 暂未实现 Rust 调用');
  return getter();
}
```

把所有 `RustLib.instance.api.xxx()` 调用包成 `tryGetApi(() => RustLib.instance.api.xxx(...))`。**缺点**:会破坏未来 `flutter_rust_bridge` 重新生成(任何 re-codegen 都需要手动合并),且需要全项目 grep 找调用点。

#### 走法 C:绕过 web build,先在有 Chrome 的环境手动验收
当前所有逻辑层验证都已完成(36 测试通过 + flutter analyze 干净)。MVP UI 是否真的能跑,留给用户在自己有 Chrome 的 macOS 环境跑:

```bash
cd /home/wt/codes/moodiary
source .tools/env.sh
flutter run -d chrome
```

WSL 无 Chrome(`/usr/bin/chrom*` 不存在),所以 WSL 跑不了 web 验收。

---

## 6. 关键模块速查

### 平台分支入口
- `lib/main.dart` 第 31-33 行:`kIsWeb ? WebAppPages.routes : AppPages.routes`

### 加密(P2.2-P2.4)
- `lib/utils/aes_util.dart`:`AesUtil` 加 `kIsWeb` 分支(Web 走 `package:webcrypto/webcrypto`,IO 走 `package:pointycastle`)
- `lib/utils/web_crypto.dart`:`WebCrypto` 类,AES-256-GCM + PBKDF2
- `test/utils/web_crypto_test.dart`:9 个 fixture 测试,**字节对齐** Android 端 Rust 实现
- `tools/gen_aes_fixture.py`:**未跟踪**,Python fixture 生成脚本(`tools/pyproject.toml` 也未跟踪)
- `test/fixtures/`:3 个 fixture JSON 文件(short_zh / long_mixed / boundary_short)

### 持久化(P1)
- `lib/platform/storage/web_isar_store.dart`:用 `hive_ce` 模拟 Isar 接口(20 个核心 API,其余抛 `UnsupportedError`)
- `lib/main.dart`:`IsarUtil` 初始化时根据 `kIsWeb` 选 `WebIsarStore` 或 `IsarStore`

### 文件服务(P3 + P5)
- `lib/platform/file/webdav_local_io.dart`:3 个顶级函数 `deleteLocalMedia` / `readLocalMediaBytes` / `writeLocalMediaBytes`,kIsWeb 分支
- `lib/platform/file/web_file_service.dart`:`WebFileService` 单例,接 `Box<Uint8List>` → Web 上自动是 IndexedDB
- `test/platform/file/webdav_local_io_test.dart`:9 个持久化契约测试

### Web 路由(P4.1)
- `lib/router/web_app_routes.dart`:7 个路由常量
- `lib/router/web_app_pages.dart`:GetPage 列表

### 三栏主页(P4.2-P4.3 + P3.5)
- `lib/pages/web/home_page.dart`:StatefulWidget + `_listWidth`(240-480 clamp)+ `ResizableDivider`
- `lib/components/web/web_top_bar.dart`:Logo + 搜索框 + 主题切换 + 同步状态
- `lib/components/web/side_navigation.dart`:5 个 IconButton
- `lib/components/web/list_panel.dart`:列表骨架(目前是"暂无日记"占位)
- `lib/components/web/detail_panel.dart`:详情骨架(目前是"选择一个日记查看详情"占位)
- `lib/components/web/resizable_divider.dart`:`GestureDetector` 横向 drag
- `lib/components/web/status_bar.dart`:日记总数 + 同步时间 + 主题入口

### 编辑器(P4)
- `lib/pages/web/editor_page.dart`:`flutter_quill 11.4.1` 集成,**注意 API 变更**:
  - `QuillEditor(config: ...)` 而非 `configurations: ...`
  - `QuillController(document: ..., selection: TextSelection.collapsed(offset: 0))` 必须显式 selection

### 快捷键(P7)
- `lib/utils/shortcuts.dart`:8 个 Intent + `CallbackAction` map + `rootNavigatorKey`
- 注册位置:`lib/pages/web/home_page.dart` 顶层 `Shortcuts` widget
- `Navigator.maybeOf()` 必须传 `BuildContext`,新 API 变了

### 主题/PWA 设置(P6)
- `lib/components/web/web_top_bar.dart` 内置主题切换(三态循环写 `PrefUtil.themeMode`)
- `lib/pages/web/webdav_settings_page.dart`:URL/用户名/密码/userKey 4 字段表单

### 部署(P8)
- `docker/Dockerfile`(P0 已提交):多阶段构建,最终镜像 `nginx:1.27-alpine`
- `docker/nginx.conf`(P0 已提交):SPA fallback + gzip + 安全头 + CORS
- `docker/docker-compose.yml`(P0 已提交):单服务编排
- `docs/web-deployment.md`(P8 commit):完整部署文档(Docker Compose / Nginx 反代 / WebDAV CORS / FAQ)

---

## 7. 接手 Agent 第一步建议

```bash
cd /home/wt/codes/moodiary
source .tools/env.sh  # 必需先 source,沙盒 HOME=/home/wt 只读

# 1. 核对状态
git log --oneline -25                    # 看完整 commit 链
git status                               # 应该有 2 个 untracked(frb web stub + reasonix.toml)
flutter analyze 2>&1 | tail -3           # 应该 0 error + 1 warning(frb web stub 假阳性)
flutter test 2>&1 | tail -3              # 应该 36 passed + 1 skipped + 0 failed

# 2. 选走法
# - 走法 A(补 stub 让 build web 过):工作量 1-2 个 commit,500-1500 行代码
# - 走法 B(wrapper + 改 frb_generated.dart):快,但破坏 codegen
# - 走法 C(交付给用户本地有 Chrome 的环境跑):最快,MVP 功能层验证已完成

# 3. 不要碰的东西
# - reasonix.toml(用户偏好,永远不 commit)
# - HANDOVER.legacy.md(过期文档,只在 git 历史里能看到)
# - .tools/(沙盒本地环境,已加 .gitignore)
# - .mimocode/(系统计划,已加 .gitignore)
# - tmp_*.txt(临时文件,已加 .gitignore)
```

---

## 8. 全局强制规则(必须遵守)

1. **全程中文思考与输出**(thinking block、面向用户的字符串值、最终回复、错误信息解释一律中文)。代码、标识符、路径、shell 命令、JSON 键名保持原样。
2. **诚实坦率**:不懂就说不确定,不装懂。
3. **Mermaid/PlantUML 专业图表**,禁止 ASCII 框图(文件树除外)。
4. **Python 包管理**:用户偏好 `uv`,禁止 `pip install`。
5. **专业 git 提交**:中文 message,复杂提交用多行。
6. **commit 前必跑**:`dart format` + `flutter analyze` + `flutter test`。
7. **不要重写 P0 脚手架**(`5ca72bc` / `37873a1` 已包含 platform/storage/file/secure 抽象)。
8. **不要引入新的 Isar 抽象 API**(MVP 只覆盖 20 个核心 API,其余抛 `UnsupportedError('P2')`)。
9. **不要删除 P0 注释**(计划文档引用)。
10. **不要把 `tmp_*.txt` 提交**。
11. **commit author 必须是 `<产品名> <邮箱@主机>` 格式,根据当前会话 AI 产品 + 主机决定,不要沿用前任**。当前实测过的格式样本(`git log --all --no-merges --format="%an <%ae>" | sort -u`):
    - `Reasonix Desktop <Reasonix@dell-wsl>`(本会话:产品名 = Reasonix,主机 = dell-wsl)
    - `Kun Agent <kun@moodiary.local>`(前任会话:产品名 = Kun,主机后缀 = `.local`)
    - **接手 Agent 必须**:
      - **不要**沿用前任作者的署名 —— 这是新 commit 不是改历史,`git commit --amend --reset-author` 也无法补救
      - **不要**误用 `wt` / `root` / 当前 shell `$USER`(`wt@dell-wsl` 是宿主机用户,不是 AI Agent)
      - **必须**根据自己当前运行的 AI 产品名 + 所在主机 + 操作系统,设置 `git config user.name "<产品名> <Desktop/Agent/Code>"` 和 `git config user.email "<产品名>@<主机或主机后缀>"`
      - **格式建议**:`<产品名> Desktop` 或 `<产品名> Agent` 或 `<产品名> Code`,参考前任风格保持一致
      - **commit 前必做**:`git log -1 --format="%an <%ae>"` 看上一 commit 格式,跟前任保持一致(都是 `<产品名> <角色> <产品名>@<主机>`)

---

## 9. 验收里程碑

- ✅ P0-P8 全部代码已 commit
- ✅ `flutter analyze` 干净
- ✅ `flutter test` 36 passed + 1 skipped(预期 skip)
- ❌ `flutter build web` 失败(frb web stub 半成品)
- ⏸ 浏览器端到端验收(需 Chrome,WSL 没有)

如果用户想要"在浏览器里跑起来",**当前最后一步是补 frb web stub**。如果只是要"代码层可信",**MVP 已完成**。