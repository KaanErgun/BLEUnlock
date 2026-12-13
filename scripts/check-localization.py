#!/usr/bin/env python3
"""Check parsed string tables against Base resources and literal Swift references."""

from pathlib import Path
import plistlib
import re
import subprocess
import sys
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "BLEUnlock"
LOCATION_KEYS = {"NSLocationUsageDescription", "NSLocationWhenInUseUsageDescription"}


def fail(message):
    raise ValueError(message)


def string_table(path):
    subprocess.check_output(["plutil", "-lint", str(path)], stderr=subprocess.STDOUT)
    data = plistlib.loads(subprocess.check_output([
        "plutil", "-convert", "xml1", "-o", "-", str(path)
    ]))
    if not isinstance(data, dict) or not all(
        isinstance(key, str) and isinstance(value, str) for key, value in data.items()
    ):
        fail(f"{path.relative_to(ROOT)}: expected a string dictionary")
    return data


def require_keys(label, actual, expected):
    missing, extra = expected - actual, actual - expected
    if missing or extra:
        fail(f"{label}: missing={sorted(missing)}, extra={sorted(extra)}")


def check_location_usage(locales):
    # Hardened Runtime suppresses the permission prompt without this entitlement.
    entitlements = plistlib.loads((APP / "BLEUnlock.entitlements").read_bytes())
    if entitlements.get("com.apple.security.personal-information.location") is not True:
        fail("BLEUnlock.entitlements: Location access is required for the safe zone prompt")
    fallback = plistlib.loads((APP / "Info.plist").read_bytes())
    for locale in locales:
        path = locale / "InfoPlist.strings"
        table = string_table(path)
        require_keys(str(path.relative_to(ROOT)), set(table), LOCATION_KEYS)
        for key in LOCATION_KEYS:
            if not table[key].strip():
                fail(f"{path.relative_to(ROOT)}: empty {key}")
            if locale.name == "Base.lproj" and fallback.get(key) != table[key]:
                fail(f"Info.plist: {key} must match Base.lproj/InfoPlist.strings")


def main():
    locales = sorted(APP.glob("*.lproj"))
    check_location_usage(locales)
    base = set(string_table(APP / "Base.lproj/Localizable.strings"))
    if not base:
        fail("Base Localizable.strings has no keys")
    for locale in locales:
        path = locale / "Localizable.strings"
        require_keys(str(path.relative_to(ROOT)), set(string_table(path)), base)

    references = set()
    for path in APP.rglob("*.swift"):
        references.update(re.findall(r'\bt\s*\(\s*"([^"\\]*)"\s*\)', path.read_text()))
    require_keys("Swift t(...) references", references, base)

    # Base AboutBox is a XIB; its copyright and license remain untranslated.
    about_xib = ET.parse(APP / "Base.lproj/AboutBox.xib")
    about_titles = {
        f"{node.attrib['id']}.title" for node in about_xib.iter()
        if node.get("title") and node.get("id")
    }
    copyright_key = "GN4-8z-o8I.title"
    if copyright_key not in about_titles:
        fail("AboutBox copyright exception no longer matches the Base XIB")
    about_keys = about_titles - {copyright_key}
    if not about_keys:
        fail("Base AboutBox.xib has no localizable titles")
    for locale in locales:
        if locale.name != "Base.lproj":
            path = locale / "AboutBox.strings"
            require_keys(str(path.relative_to(ROOT)), set(string_table(path)), about_keys)

    print(f"l10n: {len(locales)} locales, {len(base)} keys, {len(about_keys)} AboutBox keys, "
          f"{len(LOCATION_KEYS)} location permission keys")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        print(f"l10n: FAIL ({error.output.decode().strip()})", file=sys.stderr)
        sys.exit(1)
    except (ValueError, OSError, ET.ParseError) as error:
        print(f"l10n: FAIL ({error})", file=sys.stderr)
        sys.exit(1)
