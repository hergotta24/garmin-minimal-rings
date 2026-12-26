#!/usr/bin/env python3
"""Dependency-free structural checks for the Connect IQ project."""
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
required = [
    "manifest.xml",
    "monkey.jungle",
    "source/MinimalRingsApp.mc",
    "source/MinimalRingsView.mc",
    "resources/strings/strings.xml",
    "resources/settings/properties.xml",
    "resources/settings/settings.xml",
    "resources/drawables/drawables.xml",
    "resources/drawables/launcher_icon.svg",
]
errors = []

for rel in required:
    path = ROOT / rel
    if not path.is_file():
        errors.append(f"missing {rel}")

for rel in ["manifest.xml", "resources/strings/strings.xml", "resources/settings/properties.xml",
            "resources/settings/settings.xml", "resources/drawables/drawables.xml",
            "resources/drawables/launcher_icon.svg"]:
    try:
        ET.parse(ROOT / rel)
    except Exception as exc:
        errors.append(f"invalid XML {rel}: {exc}")

manifest = (ROOT / "manifest.xml").read_text(encoding="utf-8")
view = (ROOT / "source/MinimalRingsView.mc").read_text(encoding="utf-8")
app = (ROOT / "source/MinimalRingsApp.mc").read_text(encoding="utf-8")

checks = {
    "fr265 target": 'iq:product id="fr265"' in manifest,
    "watch-face type": 'type="watchface"' in manifest,
    "API 5.2 floor": 'minSdkVersion="5.2.0"' in manifest,
    "sensor-history permission": 'id="SensorHistory"' in manifest,
    "app entry class": "class MinimalRingsApp" in app,
    "watch-face view": "extends WatchUi.WatchFace" in view,
    "steps ring": "activity.steps" in view and '"STEPS"' in view,
    "active ring": "activeMinutesWeek" in view and '"ACTIVE"' in view,
    "body battery ring": "getBodyBatteryHistory" in view and '"BODY"' in view,
    "heart rate": "currentHeartRate" in view and "_drawWaveform" in view,
    "battery percentage": "getSystemStats().battery" in view,
    "weather": "getCurrentConditions" in view,
    "sleep score": '"SLEEP SCORE"' in view,
    "always-on mode": "onEnterSleep" in view and "_lowPower" in view,
}
for name, passed in checks.items():
    if not passed:
        errors.append(f"failed feature check: {name}")

# Catch common edit mistakes before invoking Monkey C.
for rel in ["source/MinimalRingsApp.mc", "source/MinimalRingsView.mc"]:
    text = (ROOT / rel).read_text(encoding="utf-8")
    for opening, closing in [("{", "}"), ("(", ")"), ("[", "]")]:
        if text.count(opening) != text.count(closing):
            errors.append(f"unbalanced {opening}{closing} in {rel}")

if errors:
    print("FAILED")
    for error in errors:
        print(f"- {error}")
    sys.exit(1)

print(f"PASS: {len(required)} required files, 6 XML documents, {len(checks)} feature checks")
