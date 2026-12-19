"""Check build inputs without needing an Apple signing team."""

import json
import os
import plistlib
import xml.etree.ElementTree as ET
from pathlib import Path

from openstep_parser import OpenStepDecoder

p = Path(__file__).resolve().parents[1]
tree = OpenStepDecoder.ParseFromString(
    (p / "KroSecret.xcodeproj/project.pbxproj").read_text()
)
objects = tree["objects"]
target = objects[objects[tree["rootObject"]]["targets"][0]]
assert len(target["buildPhases"]) == 5
scheme = p / "KroSecret.xcodeproj/xcshareddata/xcschemes/KroSecret.xcscheme"
scheme_tree = ET.parse(scheme)
scheme_buildable = scheme_tree.find(".//BuildableReference")
assert scheme_buildable is not None
assert (
    scheme_buildable.attrib["BlueprintIdentifier"]
    == objects[tree["rootObject"]]["targets"][0]
)
assert scheme_buildable.attrib["BlueprintName"] == "KroSecret"
assert target["isa"] == "PBXNativeTarget"
for k, d in objects.items():
    if d["isa"] == "PBXGroup":
        for child in d["children"]:
            assert objects[child]["isa"] in {"PBXFileReference", "PBXGroup", "PBXVariantGroup"}
    if d["isa"] == "PBXBuildFile":
        assert objects[d["fileRef"]]["isa"] == "PBXFileReference"
    if d["isa"] == "PBXFileReference" and d["sourceTree"] == "<group>":
        file = p / d["path"]
        assert file.exists(), file
    for name in [
        "fileRef",
        "buildConfigurationList",
        "baseConfigurationReference",
        "mainGroup",
        "productReference",
    ]:
        if name in d:
            assert d[name] in objects, (k, name)
    for name in ["children", "files", "buildPhases", "buildConfigurations", "targets"]:
        for ref in d.get(name, []):
            assert ref in objects, (k, name, ref)
for cid in objects[target["buildConfigurationList"]]["buildConfigurations"]:
    cfg = objects[cid]["buildSettings"]
    assert cfg["TARGETED_DEVICE_FAMILY"] == "1"
    assert cfg["SUPPORTS_MACCATALYST"] == "NO"
    info = plistlib.loads((p / cfg["INFOPLIST_FILE"]).read_bytes())
    assert info["NSMicrophoneUsageDescription"]
    assert info["NSHumanReadableCopyright"] == "Dev @krofullpower"
for fw in ("LiveKitWebRTC", "Python"):
    path = p / "Vendor" / (fw + ".xcframework")
    slices = plistlib.loads((path / "Info.plist").read_bytes())["AvailableLibraries"]
    assert len(slices) == 2
    for s in slices:
        assert s["SupportedPlatform"] == "ios"
        binary = path / s["LibraryIdentifier"] / s["BinaryPath"]
        assert binary.stat().st_size > 100000 and os.access(binary, os.X_OK)
for d in ("ios-arm64", "ios-arm64_x86_64-simulator"):
    modules = p / "Vendor/Python.xcframework" / d / "lib-arm64/python3.14/lib-dynload"
    for name in ["_ctypes", "_asyncio", "_socket", "_sqlite3", "_ssl", "select"]:
        assert list(modules.glob(name + ".*.so")), name
assert len(json.loads((p / "Core/presets.json").read_text())) == 15
assert not list((p / "app").glob("*.session*"))
print("Project references, iPhone destination, embedded runtimes and bank checked.")
