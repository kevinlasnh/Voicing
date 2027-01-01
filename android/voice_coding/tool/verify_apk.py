"""在发布机器上直接核对打包后的 Flutter 资源，防止图标字体缺失或被错误裁剪。"""
from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path


def required_glyphs(project: Path, flutter: Path) -> dict[str, int]:
    # 读取构建所用 Flutter SDK 的实际码位，升级 SDK 时无需手工维护另一份编号。
    material = flutter / "packages/flutter/lib/src/material/icons.dart"
    definitions = dict(re.findall(
        r"static const IconData (\w+)\s*=\s*IconData\((0x[\da-fA-F]+),",
        material.read_text(encoding="utf-8"),
    ))
    uses = {
        name for path in (project / "lib").rglob("*.dart")
        for name in re.findall(r"\bIcons\.(\w+)", path.read_text(encoding="utf-8"))
    }
    if not uses or uses.difference(definitions):
        raise ValueError(f"无法核对 MaterialIcons 码位 {sorted(uses.difference(definitions))}")
    return {name: int(definitions[name], 16) for name in sorted(uses)}


def verify_version(package: Path, project: Path) -> None:
    # 本地直接执行 Gradle 可能复用过期的 local.properties。以 Android
    # 实际安装时读取的 Manifest 为准，同时核对版本名称和单调递增的构建号。
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    aapt = shutil.which("aapt")
    if sdk and not aapt:
        candidates = sorted((Path(sdk) / "build-tools").glob("*/aapt"))
        if candidates:
            aapt = str(candidates[-1])
    if not aapt:
        raise RuntimeError("未找到 Android SDK build-tools/aapt")
    manifest = subprocess.check_output([aapt, "dump", "badging", str(package)], text=True)
    package_info = next(line for line in manifest.splitlines() if line.startswith("package:"))
    pubspec = (project / "pubspec.yaml").read_text(encoding="utf-8")
    expected = re.search(r"^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$", pubspec, re.MULTILINE)
    if not expected:
        raise ValueError("pubspec.yaml 缺少有效版本号")
    version, build = expected.groups()
    if f"versionName='{version}'" not in package_info or f"versionCode='{build}'" not in package_info:
        raise ValueError(f"APK 版本与 pubspec.yaml 不符，预期 {version}+{build}，实际 {package_info}")
    print(f"Verified APK version {version}+{build}")


def verify(package: Path) -> None:
    project = Path(__file__).resolve().parents[1]
    verify_version(package, project)
    flutter_bin = shutil.which("flutter")
    if not flutter_bin:
        raise RuntimeError("需要构建使用的 Flutter SDK")
    expected = required_glyphs(project, Path(flutter_bin).resolve().parents[1])
    root = "assets/flutter_assets/"
    with zipfile.ZipFile(package) as apk:
        if apk.read(root + "assets/config.yaml") != (project / "assets/config.yaml").read_bytes():
            raise ValueError("APK 的运行配置与源码不一致")
        manifest = json.loads(apk.read(root + "FontManifest.json"))
        entry = next(item for item in manifest if item["family"] == "MaterialIcons")
        # 只读取字体清单列出的实际文件。fc-query 来自 Ubuntu 的 fontconfig，
        # 能检查字形覆盖范围，避免误把存在但缺字的 OTF 判定为正常。
        with tempfile.TemporaryDirectory() as folder:
            font = Path(folder) / "icons.otf"
            font.write_bytes(apk.read(root + entry["fonts"][0]["asset"]))
            charset = subprocess.check_output(
                ["fc-query", "--format=%{charset}", str(font)], text=True
            )
    ranges = [item.split("-") for item in charset.split()]
    missing = [name for name, code in expected.items()
               if not any(int(r[0], 16) <= code <= int(r[-1], 16) for r in ranges)]
    if missing:
        raise ValueError(f"发布包缺少图标 {missing}")
    print(f"Verified APK config and {len(expected)} MaterialIcons glyphs: {', '.join(expected)}")


if __name__ == "__main__":
    verify(Path(sys.argv[1]))
