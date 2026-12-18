"""Resolve Android metadata once; reject duplicate versions before downloading the SDK."""
import configparser
import re
import sys
from pathlib import Path

def load(path):
    parser = configparser.RawConfigParser(strict=True)
    # project.godot has an unsectioned header. Only [application] onwards matters.
    data = path.read_text(encoding="utf-8")
    parser.read_string(data[data.index("["):])
    return parser

def resolve(game, channel):
    project = load(game / "project.godot")
    presets = load(game / "export_presets.cfg")
    name = project["application"]["config/version"].strip('"')
    if not re.fullmatch(r"\d+\.\d+\.\d+(?:-rc\.\d+)?", name):
        raise ValueError("Invalid version name")
    codes = []
    for section in presets.sections():
        if not section.endswith(".options"):
            continue
        data = presets[section]
        if data["version/name"].strip('"') != name:
            raise ValueError("Preset/project version mismatch")
        codes.append(int(data["version/code"]))
    if len(codes) != 2 or codes[0] != codes[1] or not 0 < codes[0] < 2100000000:
        raise ValueError("Android version codes must be two equal positive integers")
    code = codes[0]
    if channel not in ("test", "release"):
        raise ValueError("Unknown channel")
    if channel == "release" and "-rc." in name:
        raise ValueError("Release candidate is not an official stable release")
    root = game / "builds"
    prior = (root / "release").glob("v*/version.code") if channel=="release" else root.glob("v*/version.code")
    for old in prior:
        if code <= int(old.read_text().strip()):
            raise ValueError(f"Version code {code} does not exceed {old.parent.name}")
    return f"VERSION_NAME={name}\nVERSION_CODE={code}\nAPK_NAME=Traffic_Police_Simulator_v{name}.apk\n"

if __name__ == "__main__":
    output = resolve(Path(sys.argv[1]), sys.argv[3])
    with open(sys.argv[2], "a", encoding="utf-8") as env:
        env.write(output)
    print(output.strip())
