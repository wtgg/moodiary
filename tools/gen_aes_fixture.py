#!/usr/bin/env python3
"""生成 Android 端 AES 加密 fixture (P2.4)

字节对齐 Android 端 Rust 实现 (lib/src/rust/api/aes.rs):
- KDF: PBKDF2-HMAC-SHA256, 100_000 迭代, 32 字节输出
- AEAD: AES-256-GCM, 12 字节随机 nonce, 16 字节 MAC
- 输出格式: [nonce(12) ‖ ciphertext(N) ‖ mac(16)]
- AAD: 空

生成的 fixture 写到 test/fixtures/aes_android_fixture.json,
由 Dart 单测 test/utils/web_crypto_test.dart 读取并验证
WebCrypto.decrypt() 能字节对齐还原 plaintext.

用法:
  uv run tools/gen_aes_fixture.py
  # 或
  uv run python tools/gen_aes_fixture.py
"""
from __future__ import annotations

import json
import os
import secrets
import sys
from pathlib import Path

from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
from cryptography.hazmat.primitives import hashes

# 与 Android 端 Rust ring 一致
PBKDF2_ITERATIONS = 100_000
KEY_LENGTH = 32  # 256-bit
NONCE_LENGTH = 12
MAC_LENGTH = 16


def derive_key(salt: bytes, user_key: bytes) -> bytes:
    """PBKDF2-HMAC-SHA256 → 32 字节."""
    kdf = PBKDF2HMAC(
        algorithm=hashes.SHA256(),
        length=KEY_LENGTH,
        salt=salt,
        iterations=PBKDF2_ITERATIONS,
    )
    return kdf.derive(user_key)


def encrypt(key: bytes, plaintext: bytes) -> bytes:
    """AES-256-GCM 输出 [nonce(12) ‖ ciphertext(N) ‖ mac(16)]."""
    aes = AESGCM(key)
    nonce = secrets.token_bytes(NONCE_LENGTH)  # 12 字节 CSPRNG
    ct_with_tag = aes.encrypt(nonce, plaintext, associated_data=None)
    return nonce + ct_with_tag  # cryptography 库自动追加 16B tag


def decrypt(key: bytes, blob: bytes) -> bytes:
    """AES-256-GCM 拆分 [nonce ‖ ct ‖ mac] 还原明文."""
    aes = AESGCM(key)
    nonce = blob[:NONCE_LENGTH]
    ct_with_tag = blob[NONCE_LENGTH:]
    return aes.decrypt(nonce, ct_with_tag, associated_data=None)


def build_case(name: str, salt: str, user_key: str, plaintext: str) -> dict:
    """生成单条 fixture case."""
    salt_b = salt.encode("utf-8")
    user_key_b = user_key.encode("utf-8")
    plaintext_b = plaintext.encode("utf-8")

    key = derive_key(salt_b, user_key_b)
    blob = encrypt(key, plaintext_b)
    # 验证 round-trip
    recovered = decrypt(key, blob).decode("utf-8")
    assert recovered == plaintext, f"round-trip 失败: {recovered!r} != {plaintext!r}"

    return {
        "name": name,
        "salt": salt,
        "userKey": user_key,
        "plaintext": plaintext,
        "derivedKeyHex": key.hex(),
        "encryptedDataHex": blob.hex(),
    }


# 3 组不同长度/内容的 fixture
CASES = [
    build_case(
        name="short_zh",
        salt="user-uuid-12345",
        user_key="moodiary-2024",
        plaintext="今天的天气真好",
    ),
    build_case(
        name="long_mixed",
        salt="a" * 36,
        user_key="b" * 32,
        plaintext="Mixed test: 中英文 + 1234567890 + !@#$%^&*() + emoji 🎉",
    ),
    build_case(
        name="boundary_short",
        salt="x",
        user_key="y",
        plaintext="A",  # 1 字节 plaintext → 12 + 1 + 16 = 29 字节
    ),
]


def main() -> int:
    out = Path(__file__).parent.parent / "test" / "fixtures" / "aes_android_fixture.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "version": 1,
        "comment": "字节对齐 Android 端 ring::pbkdf2 + ring::aead::AES_256_GCM",
        "cases": CASES,
    }
    out.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {len(CASES)} cases to {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
