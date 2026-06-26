#!/usr/bin/env python3
"""
将 lib/ 中所有 IsarUtil.xxx 调用替换为 PlatformStorage.instance.xxx

tools/refactor_isar_calls.py [TARGET_DIR]

- TARGET_DIR: 默认 lib/(递归)
- 仅修改 .dart 文件
- 自动跳过 platform/ 与 persistence/isar.dart(避免循环)
- 备份原文件到 .bak(可在 diff 确认后删除)

替换规则:
- `IsarUtil.methodName(...)` → `PlatformStorage.instance.methodName(...)`
- `await IsarUtil.methodName(...)` → `await PlatformStorage.instance.methodName(...)`
- 跳过 `IsarUtil.initIsar()` 这类初始化调用(保留)
"""
import re
import sys
from pathlib import Path

DEFAULT_TARGET = Path("lib")
SKIP_DIRS = {"platform", "persistence", ".dart_tool", "build"}
INIT_METHODS = {"initIsar", "dataMigration"}


def refactor(text: str) -> str:
    """替换 IsarUtil.method → PlatformStorage.instance.method"""
    pattern = re.compile(r"\bIsarUtil\.([a-zA-Z_][a-zA-Z0-9_]*)")

    def repl(m: re.Match) -> str:
        name = m.group(1)
        if name in INIT_METHODS:
            # 初始化方法保留原状(由 main.dart 显式调用)
            return m.group(0)
        return f"PlatformStorage.instance.{name}"

    return pattern.sub(repl, text)


def should_skip(path: Path) -> bool:
    parts = set(path.parts)
    return bool(parts & SKIP_DIRS)


def main() -> int:
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_TARGET
    if not target.exists():
        print(f"❌ 目标目录不存在: {target}", file=sys.stderr)
        return 1

    changed = 0
    for dart_file in target.rglob("*.dart"):
        if should_skip(dart_file):
            continue
        original = dart_file.read_text(encoding="utf-8")
        updated = refactor(original)
        if updated != original:
            backup = dart_file.with_suffix(dart_file.suffix + ".bak")
            backup.write_text(original, encoding="utf-8")
            dart_file.write_text(updated, encoding="utf-8")
            changed += 1
            print(f"✏️  {dart_file}")

    print(f"\n✅ 共修改 {changed} 个文件(备份 .bak)")
    return 0


if __name__ == "__main__":
    sys.exit(main())