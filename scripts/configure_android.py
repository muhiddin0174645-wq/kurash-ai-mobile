#!/usr/bin/env python3
import re
import shutil
from pathlib import Path


def patch_manifest(manifest_path: Path) -> None:
    text = manifest_path.read_text(encoding="utf-8")

    for perm in (
        '    <uses-permission android:name="android.permission.INTERNET" />',
        '    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />',
    ):
        if perm.strip() not in text:
            text = re.sub(
                r"(<manifest[^>]*>)",
                r"\1" + "\n" + perm,
                text,
                count=1,
            )

    text = re.sub(
        r'android:label="[^"]*"',
        'android:label="Kurash AI"',
        text,
        count=1,
    )

    if "android:networkSecurityConfig=" not in text:
        text = re.sub(
            r"(<application\b)",
            r'\1' + '\n        android:networkSecurityConfig="@xml/network_security_config"',
            text,
            count=1,
        )

    manifest_path.write_text(text, encoding="utf-8")


def patch_min_sdk(app_dir: Path) -> None:
    kts = app_dir / "build.gradle.kts"
    groovy = app_dir / "build.gradle"
    if kts.is_file():
        s = kts.read_text(encoding="utf-8")
        s_new = re.sub(
            r"minSdk\s*=\s*(?:flutter\.minSdkVersion|\d+)",
            "minSdk = 24",
            s,
            count=1,
        )
        if s_new != s:
            kts.write_text(s_new, encoding="utf-8")
            print("Patched minSdk = 24 in build.gradle.kts")
    elif groovy.is_file():
        s = groovy.read_text(encoding="utf-8")
        s_new = re.sub(
            r"minSdk(?:Version)?\s+(?:=\s*)?(?:flutter\.minSdkVersion|\d+)",
            "minSdkVersion 24",
            s,
            count=1,
        )
        if s_new != s:
            groovy.write_text(s_new, encoding="utf-8")
            print("Patched minSdkVersion 24 in build.gradle")


def main() -> None:
    root = Path.cwd()
    manifest = root / "android/app/src/main/AndroidManifest.xml"
    if not manifest.is_file():
        raise FileNotFoundError(f"Manifest not found: {manifest}")

    patch_manifest(manifest)
    print("Patched AndroidManifest.xml")

    main_xml = root / "android/app/src/main/res/xml"
    debug_xml = root / "android/app/src/debug/res/xml"
    main_xml.mkdir(parents=True, exist_ok=True)
    debug_xml.mkdir(parents=True, exist_ok=True)

    shutil.copy2(
        root / "android_config/network_security_config_release.xml",
        main_xml / "network_security_config.xml",
    )
    shutil.copy2(
        root / "android_config/network_security_config_debug.xml",
        debug_xml / "network_security_config.xml",
    )
    shutil.copy2(
        root / "android_config/proguard-rules.pro",
        root / "android/app/proguard-rules.pro",
    )
    print("Copied network_security_config.xml and proguard-rules.pro")

    patch_min_sdk(root / "android/app")


if __name__ == "__main__":
    main()
