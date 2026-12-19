#!/usr/bin/env python3
"""Generate disposable Windows/Android Flutter platform folders for this POC."""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
from pathlib import Path


def configure_android_manifest(manifest: Path) -> None:
    """Add camera permission and disable Android backup for the encrypted POC key."""
    text = manifest.read_text(encoding="utf-8")
    permission = '    <uses-permission android:name="android.permission.CAMERA" />'

    if "android.permission.CAMERA" not in text:
        application_line = re.search(r"(?m)^\s*<application\b", text)
        if application_line is None:
            raise RuntimeError(f"Could not find <application> in {manifest}")
        indent = re.match(r"\s*", text[application_line.start()]).group()
        text = (
            text[:application_line.start()]
            + indent + permission + "\n"
            + text[application_line.start():]
        )

    application = re.search(r"<application\b[^>]*>", text, flags=re.DOTALL)
    if application is None:
        raise RuntimeError(f"Could not find opening <application> tag in {manifest}")

    tag = application.group(0)
    backup_attribute = re.compile(
        r'android:allowBackup\s*=\s*(".*?"|\'.*?\')',
        flags=re.DOTALL,
    )
    if backup_attribute.search(tag):
        tag = backup_attribute.sub('android:allowBackup="false"', tag, count=1)
    else:
        tag = tag[:-1] + ' android:allowBackup="false">'

    text = text[:application.start()] + tag + text[application.end():]
    if "android.permission.CAMERA" not in text:
        raise RuntimeError("Camera permission was not added to the generated manifest.")
    if 'android:allowBackup="false"' not in tag:
        raise RuntimeError("Android backup protection was not applied to the POC manifest.")

    manifest.write_text(text, encoding="utf-8")


def main() -> int:
    if len(sys.argv) != 2:
        print(
            "Usage: python scripts/prepare_poc.py <empty-output-directory>",
            file=sys.stderr,
        )
        return 2

    source = Path(__file__).resolve().parents[1]
    target = Path(sys.argv[1]).expanduser().resolve()

    if target.exists() and any(target.iterdir()):
        print(f"Refusing to overwrite non-empty directory: {target}", file=sys.stderr)
        return 2

    target.parent.mkdir(parents=True, exist_ok=True)
    flutter_args = [
        "create",
        "--platforms=windows,android",
        "--org",
        "com.factoryerp",
        "--project-name",
        "factory_employee_client_poc",
        str(target),
    ]

    if sys.platform == "win32":
        # Windows Flutter is launched through flutter.bat; CreateProcess cannot
        # execute a .bat file directly, so route it through cmd.exe.
        flutter_root = Path(os.environ.get("FLUTTER_ROOT", ""))
        flutter_bat = flutter_root / "bin" / "flutter.bat"
        launcher = str(flutter_bat) if flutter_bat.exists() else "flutter"
        command = ["cmd.exe", "/d", "/c", launcher, *flutter_args]
    else:
        command = ["flutter", *flutter_args]

    subprocess.run(command, check=True)

    for folder in ("lib", "test"):
        source_folder = source / folder
        target_folder = target / folder
        if target_folder.exists():
            shutil.rmtree(target_folder)
        shutil.copytree(source_folder, target_folder)

    shutil.copy2(source / "pubspec.yaml", target / "pubspec.yaml")
    manifest = target / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    configure_android_manifest(manifest)

    print(f"Prepared disposable Flutter POC at: {target}")
    print("Verified Android camera permission and android:allowBackup=false.")
    print("Next: flutter pub get; flutter test; build/run the required platform.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
