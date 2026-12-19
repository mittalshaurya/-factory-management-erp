#!/usr/bin/env python3
"""Generate disposable Windows/Android Flutter platform folders for this POC."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path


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
    subprocess.run(
        [
            "flutter",
            "create",
            "--platforms=windows,android",
            "--org",
            "com.factoryerp",
            "--project-name",
            "factory_employee_client_poc",
            str(target),
        ],
        check=True,
    )

    for folder in ("lib", "test"):
        source_folder = source / folder
        target_folder = target / folder
        if target_folder.exists():
            shutil.rmtree(target_folder)
        shutil.copytree(source_folder, target_folder)

    shutil.copy2(source / "pubspec.yaml", target / "pubspec.yaml")

    manifest = target / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    manifest_text = manifest.read_text(encoding="utf-8")
    permission = '    <uses-permission android:name="android.permission.CAMERA" />'
    if "android.permission.CAMERA" not in manifest_text:
        application_tag = "<application"
        if application_tag not in manifest_text:
            raise RuntimeError(f"Could not find <application> in {manifest}")
        manifest_text = manifest_text.replace(
            application_tag,
            permission + "\n    " + application_tag,
            1,
        )
        manifest.write_text(manifest_text, encoding="utf-8")

    print(f"Prepared disposable Flutter POC at: {target}")
    print("Next: flutter pub get; flutter test; build/run the required platform.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
