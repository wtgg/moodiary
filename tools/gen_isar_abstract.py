#!/usr/bin/env python3
"""
扫描 lib/persistence/isar.dart 自动生成 Isar 抽象接口骨架
tools/gen_isar_abstract.py [INPUT] [OUTPUT]

- INPUT: 默认 lib/persistence/isar.dart
- OUTPUT: 默认 lib/platform/storage/isar_stub.dart

提取规则:
- 解析 class IsarUtil 中的 public static 方法(去掉 `_` 开头)
- 生成 `Future<ReturnType> methodName(...)` 接口签名
- 复杂类型 (List<Diary> 等) 保留
"""
import re
import sys
from pathlib import Path

DEFAULT_INPUT = Path("lib/persistence/isar.dart")
DEFAULT_OUTPUT = Path("lib/platform/storage/isar_stub.dart")

METHOD_RE = re.compile(
    r"static\s+(?P<async>Future<[^>]+>|[A-Za-z0-9_<>,\? ]+?)\s+"
    r"(?P<name>[a-zA-Z][a-zA-Z0-9_]*)\s*\((?P<args>[^)]*)\)"
)

IMPORT_TYPES = {
    "Diary",
    "Category",
    "Font",
    "SyncRecord",
    "DiaryMapItem",
}


def parse_methods(src: str) -> list[dict]:
    """提取 IsarUtil 类的所有 public static 方法签名"""
    methods: list[dict] = []
    seen: set[str] = set()
    for m in METHOD_RE.finditer(src):
        name = m.group("name")
        if name.startswith("_") or name in seen:
            continue
        seen.add(name)
        ret = m.group("async").strip()
        args = m.group("args").strip()
        methods.append({"name": name, "return": ret, "args": args})
    return methods


def render_stub(methods: list[dict]) -> str:
    """渲染抽象接口 Dart 代码"""
    used_types = set()
    for m in methods:
        for token in re.findall(r"\b([A-Z][A-Za-z0-9_]*)\b", m["return"] + m["args"]):
            if token in IMPORT_TYPES:
                used_types.add(token)

    imports = sorted(
        f"import 'package:moodiary/common/models/isar/{t.lower()}.dart';"
        if t in ("Diary", "Category", "Font", "SyncRecord")
        else f"import 'package:moodiary/common/models/map.dart';"
        for t in used_types
    )

    lines: list[str] = [
        "/// 自动生成 - Isar 抽象接口骨架",
        "/// 由 tools/gen_isar_abstract.py 从 lib/persistence/isar.dart 提取",
        "///",
        "/// 警告:生成结果可能不完全准确(正则解析),需要人工 review",
        "/// 后续 P1 阶段可改用 Dart Analyzer Plugin 精确提取",
        "library;",
        "",
    ]
    lines.extend(imports)
    lines.extend(
        [
            "",
            "/// Isar 持久化层抽象接口",
            "abstract class IsarStore {",
        ]
    )
    for m in methods:
        sig = f"  {m['return']} {m['name']}({m['args']});"
        lines.append(sig)
    lines.extend(
        [
            "}",
            "",
        ]
    )
    return "\n".join(lines)


def main() -> int:
    input_path = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_INPUT
    output_path = Path(sys.argv[2]) if len(sys.argv) > 2 else DEFAULT_OUTPUT

    if not input_path.exists():
        print(f"❌ 输入文件不存在: {input_path}", file=sys.stderr)
        return 1

    src = input_path.read_text(encoding="utf-8")
    methods = parse_methods(src)
    out = render_stub(methods)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(out, encoding="utf-8")
    print(f"✅ 提取 {len(methods)} 个方法,生成: {output_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())