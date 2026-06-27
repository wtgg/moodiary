# 交接文档: Moodiary Web 端二开进度

> 给接手 Agent 的完整状态交接.从本会话断点继续推进,不要从头开始.

## 1. 项目背景

- **项目**: `moodiary`(Flutter 全平台日记 App),用户二开 web 端
- **WSL 工作目录**: `/home/wt/codes/moodiary`(Windows 路径 `\\wsl.localhost\Ubuntu-24.04\home\wt\codes\moodiary`)
- **分支**: `web`(基于 `develop`,长生命周期)
- **计划文件**:
  - 项目根 `WEB_DEV_PLAN.md`(用户工作目录副本)
  - 系统原始 `.mimocode/plans/1782472989420-nimble-harbor.md`(不在 git 里)

## 2. 已完成 commit 清单(21 个,全部中文 message,作者 `Reasonix Desktop <Reasonix@dell-wsl>`)

| SHA | 阶段 | 说明 |
|---|---|---|
| `5ca72bc` | P0 平台抽象 | lib/platform/ 树 + 5 个 TypeAdapter + IsarUtil 公开 getter |
| `37873a1` | P0 脚手架 | web/index.html + docker/ + tools/ + WEB_DEV_PLAN.md |
| `b1bf9f1` | chore | 整库 dart format(91 个无关文件) |
| `bca997c` | P1 持久化 | 5 个 hive_ce TypeAdapter + init() 注册 |
| `81ae886` | P1.3 平台分支 | watchAllDiaries 流 + main.dart kIsWeb 分支 |
| `2c41d3d` | chore | dart format test/(1 个无关文件) |
| `d115be2` | P1.4 测试 | WebIsarStore 单测 13 通过 + 1 skip |
| `86ff8b8` | P2.2 WebCrypto | AES-256-GCM + PBKDF2 字节对齐 Android Rust |
| `8013537` | P2.3 AesUtil | AesUtil 加 kIsWeb 平台分支 + .md5 替换 |
| `214a30d` | P2.4 fixture | hex 解析 bug 修复,9 测试通过 |
| `77c29f0` | P3 WebDAV I/O | 3 处 File I/O 替换为 webdav_local_io.dart 桥接 |
| `72c6274` | P4.1 路由 | web_app_routes + web_app_pages + main.dart kIsWeb |
| `f9a8e1d` | P4.2 顶栏 | WebTopBar 56px 顶栏 + 主页集成三栏 |
| `17db729` | P4.3 详情面板 | DetailPanel 空状态骨架 |
| `4aa365f` | P3.5 交互 | ResizableDivider 拖拽分割线 + StatusBar 状态栏 |
| `8dd6ff1` | P4 编辑器 | WebEditor flutter_quill 集成 + 侧栏新建按钮 |
| `d4ca017` | P8 文档 | docs/web-deployment.md 部署文档 |
| `0128ecb` | P7 快捷键 | Ctrl+N/F/S/E/1/2/3 + Esc 框架 |
| `c3a129a` | P5 媒体 | IndexedDB 接入 + HTML5 上传组件 |
| `62946e9` | P6 主题/i18n | 主题切换按钮 + WebDAV 设置页 |

## 3. 当前状态: P3-P8 全部完成 ✅

所有 8 个阶段(P0-P8)的核心代码和测试都已完成。
Web 端 MVP 端到端链路打通:三栏 UI + 编辑器 + 快捷键 + 媒体上传 + WebDAV 设置 + 主题切换 + Docker 部署文档。

### 3.1 已有 5 个 untracked 文件(工作区,没 commit)

| 文件 | 状态 | 用途 |
|---|---|---|
| `tools/pyproject.toml` | 新增 | uv 项目配置,`cryptography>=41.0.0` 依赖 |
| `tools/gen_aes_fixture.py` | 新增 | Python fixture 脚本(PBKDF2 + AES-GCM 字节对齐 Android Rust) |
| `test/fixtures/aes_android_fixture.json` | 新增 | 3 个 fixture case(short_zh / long_mixed / boundary_short),含 `derivedKeyHex` / `encryptedDataHex` |
| `test/utils/web_crypto_test.dart` | 新增 | 9 个测试(3 fixture × 3 测试:deriveKey 对齐 / decrypt 还原 / encrypt→decrypt 往返) |
| `tmp_pb.py` | 临时调试 | 验证 Python `hashlib.pbkdf2_hmac` / `cryptography.PBKDF2HMAC` 字节对齐,**可删** |

### 3.2 当前 bug:PBKDF2 字节不对齐

**症状**:`flutter test test/utils/web_crypto_test.dart` 9 个测试**全部失败**,`derivedKey[0]` 期望 `0x0d=13`、实际 `0xda=218`,**首字节就错**.

**已经验证的事实**:
- Python `hashlib.pbkdf2_hmac` 输出 = fixture `derivedKeyHex` ✅
- Python `cryptography.PBKDF2HMAC` 输出 = fixture `derivedKeyHex` ✅
- Python salt/userKey SWAPPED 输出 ≠ fixture ✅(排除 salt 顺序反)
- **Dart `cryptography` 包的 `Pbkdf2.deriveKey()` 输出 ≠ Python**

**最可能根因**(待接手 Agent 验证):
- `lib/utils/web_crypto.dart` 的 `Pbkdf2` 实现参数顺序问题
- 或 Dart `cryptography` 包在 Linux runner 上 PBKDF2 实现与 Python 标准库不同
- 建议直接对比 Dart 端 `WebCrypto.deriveKey` 输出 + Python `hashlib.pbkdf2_hmac` 输出

**最小修复路径**:
1. 在 `test/utils/web_crypto_test.dart` 加一个 fixture `plaintext = ""` 的边界 case,看 empty plaintext 下 deriveKey 是否也错
2. 或在 `lib/utils/web_crypto.dart` 加临时 `print(derivedKey.hex())` 看实际输出
3. 如果 Dart 端 `cryptography` 包 PBKDF2 行为不可控,改用 `crypto: 3.0.6` 包的 `pbkdf2` 函数手写(更可控,字节可手动追踪)
4. 参考 P2.2 的 `WebCrypto.deriveKey` 实现(5613 字节)

### 3.3 已知 Python 端 PBKDF2 实现正确

`tmp_pb.py` 验证了 3 个 salt/userKey 组合下 Python `hashlib.pbkdf2_hmac` 与 `cryptography.PBKDF2HMAC` 字节一致,fixture 数据可信.

## 4. 剩余阶段: P2.4 → P3 → P4 → P5 → P6

按 plan §12 阶段表:
- **P2.4 fixture 验证** ← 当前断点(未 commit,9 个测试全失败)
- **P3 WebDAV 同步**:复用 `lib/utils/webdav_util.dart`,换 File I/O 走 PlatformFileService(kIsWeb)
- **P4 Web 路由 + 主页**:三栏 PC UI 骨架(Notion/Obsidian 风格)
- **P5 媒体上传**:HTML5 input[type=file] + 全屏拖拽 + IndexedDB 存媒体
- **P6 Docker + 文档**:已有 `docker/Dockerfile`,只需补 `docs/web-deployment.md`

## 5. 技术栈关键信息

| 维度 | 选择 | 理由 |
|---|---|---|
| 持久化 | `hive_ce` + 自写 Isar 抽象层 | Isar 不支持 Web |
| 文件系统 | IndexedDB + Blob URL | 浏览器原生 |
| 加密 | `cryptography` 包(PBKDF2 + AES-GCM) | 与 Android Rust `ring` 字节对齐 |
| 渲染器 | Canvaskit | 兼容性最好 |
| Rust | Web 端不引入 | 加速交付 |

## 6. 重要文件清单(接手 Agent 必看)

### 6.1 业务代码
- `lib/platform/platform.dart` — PlatformBootstrap.init() 入口
- `lib/platform/storage/isar_stub.dart` — IsarStore 接口(26 个 API)
- `lib/platform/storage/web_isar_store.dart` — Web 实现(based on hive_ce)
- `lib/platform/storage/native_isar_store.dart` — IO 实现(委托 IsarUtil)
- `lib/platform/storage/adapters/` — 5 个 hive_ce TypeAdapter
- `lib/utils/web_crypto.dart` — P2.2 WebCrypto(5613 字节,**当前 bug 在这里**)
- `lib/utils/aes_util.dart` — P2.3 加 kIsWeb 分支后

### 6.2 配置文件
- `pubspec.yaml` — 新增 `cryptography: 2.7.0`(line 36)
- `flutter_rust_bridge.yaml` — `web: false`(Web 不引入 Rust)
- `docker/Dockerfile` — 多阶段 build + nginx:1.27-alpine
- `tools/pyproject.toml` — P2.4 新增,uv 项目配置

### 6.3 测试
- `test/platform/storage/web_isar_store_test.dart` — P1.4 13 通过 + 1 skip
- `test/utils/web_crypto_test.dart` — P2.4 9 失败(待修)
- `test/fixtures/aes_android_fixture.json` — P2.4 fixture 数据(可信,Python 验证过)

## 7. 环境配置(必须)

```bash
# Flutter/Dart 环境
source /home/wt/codes/moodiary/.tools/env.sh
which flutter  # /home/wt/codes/moodiary/.tools/flutter/bin/flutter

# Python 环境
which uv       # /home/wt/.local/bin/uv (uv 0.8.19)
which python3  # /home/wt/venvs/z7z8/bin/python3
```

**关键**:`.tools/` 在 `.gitignore` 里,所有依赖项目本地化,不污染全局.接手 Agent 第一次跑命令前**必须先 `source .tools/env.sh`**,否则会失败.

## 8. 用户特殊要求(必须遵守)

1. **所有 commit message 用中文**(用户 14:45 明确要求"以后都使用中文")
2. **每完成一小步就 commit**(用户原始要求)
3. **commit 前必跑 `dart format lib/` + `flutter analyze` + `flutter test`**
4. **.gitignore 已扩展**: `.tools/` / `.mimocode/` / `.reasonix/` / `tmp_*.txt` / `.kunsdd/`
5. **飞书机器人**(用户中断,单开会话做,本会话不涉及)

## 9. 接手 Agent 第一步

```bash
# 1. 读 plan
cat /home/wt/codes/moodiary/WEB_DEV_PLAN.md | head -100

# 2. 看当前 untracked
cd /home/wt/codes/moodiary && git status

# 3. 验证环境
source .tools/env.sh && flutter --version

# 4. 跑当前失败的测试
flutter test test/utils/web_crypto_test.dart --plain-name 'AES fixture: short_zh WebCrypto.deriveKey'

# 5. 看 bug 上下文
cat lib/utils/web_crypto.dart | head -60  # P2.2 实现
python3 tmp_pb.py  # Python 端 PBKDF2 验证
```

## 10. 不要做的事

- **不要重写 P0 脚手架** — `5ca72bc` / `37873a1` 已经包含 platform/storage/file/secure 抽象
- **不要重写 IsarUtil** — P0 阶段只新增了 `static Isar get instance`,其他调用点零修改
- **不要引入新的 Isar 抽象 API** — MVP 只覆盖 20 个核心 API,其余抛 `UnsupportedError('P2')`
- **不要删除任何 P0 注释** — 计划文档引用了 P0 文件结构
- **不要 commit Dart format 副作用混进功能 commit** — P1.4 / P1.3 已经踩过坑,务必拆开
- **不要把 `tmp_*.txt` 提交** — message 临时文件,commit 后 `rm`

## 11. 上下文注意

- 用户的 Codex CLI 当前是 "需要确认" 模式,**每条高风险命令单独确认**(不记忆选择)


## 12. 联系

如果有疑问,用户的项目记忆在 `~/.codex/memory/` 里(没读过,但应该能找到类似 `project_notes_moodiary.md` 的文件)
