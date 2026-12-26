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
    "source/BodyBatteryHistory.mc",
    "source/BodyBatteryLevel.mc",
    "source/BodyBatteryLevelTest.mc",
    "source/Metrics.mc",
    "source/MetricsTest.mc",
    "resources/strings/strings.xml",
    "resources/drawables/drawables.xml",
    "resources/drawables/launcher_icon.svg",
]
errors = []

for rel in required:
    path = ROOT / rel
    if not path.is_file():
        errors.append(f"missing {rel}")

for rel in ["manifest.xml", "resources/strings/strings.xml", "resources/drawables/drawables.xml",
            "resources/drawables/launcher_icon.svg"]:
    try:
        ET.parse(ROOT / rel)
    except Exception as exc:
        errors.append(f"invalid XML {rel}: {exc}")

manifest = (ROOT / "manifest.xml").read_text(encoding="utf-8")
view = (ROOT / "source/MinimalRingsView.mc").read_text(encoding="utf-8")
history = (ROOT / "source/BodyBatteryHistory.mc").read_text(encoding="utf-8")
metrics = (ROOT / "source/Metrics.mc").read_text(encoding="utf-8")
app = (ROOT / "source/MinimalRingsApp.mc").read_text(encoding="utf-8")

checks = {
    "entry point": 'entry="MinimalRingsApp"' in manifest,
    "fr265 target": 'iq:product id="fr265"' in manifest,
    "watch-face type": 'type="watchface"' in manifest,
    "API 5.2 floor": 'minApiLevel="5.2.0"' in manifest,
    "sensor-history permission": 'id="SensorHistory"' in manifest,
    "app entry class": "class MinimalRingsApp" in app,
    "watch-face view": "extends WatchUi.WatchFace" in view,
    "steps ring": "activity.steps" in view and '"STEPS"' in view,
    "active ring": "activeMinutesWeek" in view and '"ACTIVE"' in view,
    "body battery ring": "getBodyBatteryHistory" in history and ":period => BodyBatteryLevel.MAX_READINGS" in history and '"BODY"' in view,
    "heart rate": "currentHeartRate" in view and "_drawWaveform" in view,
    "battery percentage": "getSystemStats().battery" in view,
    "weather": "getCurrentConditions" in view,
    "recovery time": "activity.timeToRecovery" in view and '"RECOVERY TIME"' in view,
    "empty ring draws no arc": "else if (sweep > 0)" in view and "ARC_CLOCKWISE, 90" in view,
    "temperature follows unit setting": "temperatureUnits" in view and "UNIT_STATUTE" in metrics,
    "no sleep score left behind": not re.search(r"sleep.?(score|rating)", view + metrics + app, re.I)
        and not (ROOT / "resources/settings").exists(),
    "no legacy getProperty": ".getProperty(" not in view + app,
    "always-on background is true black": "_lowPower ? Graphics.COLOR_BLACK : BG" in view,
    "always-on mode": "onEnterSleep" in view and "_lowPower" in view,
}
for name, passed in checks.items():
    if not passed:
        errors.append(f"failed feature check: {name}")

# A character missing from a bitmap font shows as an empty box on the watch.
CAPS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
glyphs_needed = {"time": "0123456789:", "large": "0123456789-", "text": "0123456789-%°• " + CAPS,
                 "label": " " + CAPS, "small": "/ " + CAPS}
for font, needed in glyphs_needed.items():
    path = ROOT / f"resources/fonts/{font}.fnt"
    present = set(re.findall(r"char id=(\d+)", path.read_text(encoding="utf-8"))) if path.is_file() else set()
    missing = [char for char in needed if str(ord(char)) not in present]
    if missing or not path.with_suffix(".png").is_file():
        errors.append(f"font {font}: missing image or characters {missing}")

# Dim labels were unreadable on the physical AMOLED screen at 2.2:1; keep text at 6:1 or better.
def luminance(rgb):
    channels = [int(rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    linear = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


colors = dict(re.findall(r"const (\w+) = 0x([0-9A-F]{6});", view))
for name in ["CREAM", "ORANGE", "AMBER", "GREEN", "LABEL"]:
    if name not in colors:
        errors.append(f"missing text color {name}")
        continue
    contrast = (luminance(colors[name]) + 0.05) / (luminance(colors["BG"]) + 0.05)
    if contrast < 6.0:
        errors.append(f"text color {name} has only {contrast:.1f}:1 contrast")

# Catch common edit mistakes before invoking Monkey C.
for rel in [name for name in required if name.endswith(".mc")]:
    text = (ROOT / rel).read_text(encoding="utf-8")
    for opening, closing in [("{", "}"), ("(", ")"), ("[", "]")]:
        if text.count(opening) != text.count(closing):
            errors.append(f"unbalanced {opening}{closing} in {rel}")

if errors:
    print("FAILED")
    for error in errors:
        print(f"- {error}")
    sys.exit(1)

print(f"PASS: {len(required)} required files, 4 XML documents, {len(checks)} feature checks")
