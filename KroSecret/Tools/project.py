"""Recreate the iPhone project. Use --discord with your own SDK distribution."""

import hashlib
import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
dc = "--discord" in sys.argv
frameworks = ["Python", "LiveKitWebRTC"]
if dc:
    if not (root / "Vendor/discord_partner_sdk.xcframework/Info.plist").is_file():
        sys.exit(
            "Place the official discord_partner_sdk.xcframework under Vendor/ first."
        )
    frameworks.append("discord_partner_sdk")
out = root / "KroSecret.xcodeproj"
out.mkdir(exist_ok=True)
objects = {}


def uid(name):
    return hashlib.sha256(name.encode()).hexdigest()[:24].upper()


def add(label, isa, **kwargs):
    if uid(label) in objects:
        raise ValueError(f"Duplicate Xcode object: {label}")
    objects[uid(label)] = {"isa": isa, **kwargs}
    return uid(label)


def encode(o, n=0):
    pad = "\t" * n
    if isinstance(o, dict):
        return (
            "{\n"
            + "".join(
                pad + "\t" + k + " = " + encode(v, n + 1) + ";\n" for k, v in o.items()
            )
            + pad
            + "}"
        )
    if isinstance(o, list):
        return (
            "(\n"
            + "".join(pad + "\t" + encode(x, n + 1) + ",\n" for x in o)
            + pad
            + ")"
        )
    if isinstance(o, int) or (len(o) == 24 and o.isalnum()):
        return str(o)
    return json.dumps(o, ensure_ascii=False)


files = []


def ref(path, kind, where="<group>"):
    f = add(
        path, "PBXFileReference", lastKnownFileType=kind, path=path, sourceTree=where
    )
    files.append(f)
    return f


def build(f, action="", **kw):
    return add("build" + f + action, "PBXBuildFile", fileRef=f, **kw)


def phase(label, kind, items, **kw):
    return add(
        label,
        kind,
        buildActionMask=2147483647,
        files=items,
        runOnlyForDeploymentPostprocessing=0,
        **kw,
    )


source = [
    build(ref("Mobile/" + n + ".mm", "sourcecode.cpp.objcpp"))
    for n in ("main", "Room", "Social", "TeleHost")
]
for name in (
    "Mobile/Room.h",
    "Mobile/TeleHost.h",
    "Mobile/Sound.hpp",
    "Mobile/Preview.hpp",
    "Core/Rack.hpp",
    "Core/Silver.hpp",
    "Core/Amplifier.hpp",
    "Core/Clippers.hpp",
    "Core/ResponseFilter.hpp",
    "Core/Neutral.inc",
    "Core/Response.inc",
    "Core/Impulses.inc",
    "Core/Bank.inc",
):
    ref(name, "sourcecode.c.h")
ref("Core/presets.json", "text.json")
ref("Config/Info.plist", "text.plist.xml")
keys = ref("Config/Keys.xcconfig", "text.xcconfig")
assets = [build(ref(a, "folder")) for a in ["Web", "app", "Notices"]]
assets.extend(
    [
        build(ref("Config/Assets.xcassets", "folder.assetcatalog")),
        build(ref("Config/PrivacyInfo.xcprivacy", "text.xml")),
    ]
)
fw = [ref("Vendor/" + f + ".xcframework", "wrapper.xcframework") for f in frameworks]
links = [build(x) for x in fw]
for k in (
    "UIKit",
    "Foundation",
    "AVFoundation",
    "AVFAudio",
    "AudioToolbox",
    "WebKit",
    "Security",
    "CoreMedia",
    "CoreVideo",
    "CoreAudio",
    "Network",
    "SystemConfiguration",
    "VideoToolbox",
    "CoreGraphics",
    "QuartzCore",
    "Metal",
    "Accelerate",
    "AuthenticationServices",
):
    links.append(
        build(
            ref(
                "System/Library/Frameworks/" + k + ".framework",
                "wrapper.framework",
                "SDKROOT",
            )
        )
    )
product = add(
    "product",
    "PBXFileReference",
    explicitFileType="wrapper.application",
    includeInIndex=0,
    path="KroSecret.app",
    sourceTree="BUILT_PRODUCTS_DIR",
)
products = add(
    "products", "PBXGroup", children=[product], name="Products", sourceTree="<group>"
)
group = add("group", "PBXGroup", children=files + [products], sourceTree="<group>")
phases = [
    phase("source", "PBXSourcesBuildPhase", source),
    phase("links", "PBXFrameworksBuildPhase", links),
    phase("assets", "PBXResourcesBuildPhase", assets),
    phase(
        "python",
        "PBXShellScriptBuildPhase",
        [],
        alwaysOutOfDate=1,
        name="Bundle Python and Telethon",
        inputPaths=[],
        outputPaths=[],
        shellPath="/bin/bash",
        shellScript='source "$PROJECT_DIR/Tools/embed.sh"\n',
    ),
    phase(
        "embed",
        "PBXCopyFilesBuildPhase",
        [
            build(
                f,
                "embed",
                settings={"ATTRIBUTES": ["CodeSignOnCopy", "RemoveHeadersOnCopy"]},
            )
            for f in fw
        ],
        dstPath="",
        dstSubfolderSpec=10,
        name="Embed Frameworks",
    ),
]


def config(scope):
    ids = []
    for name in ("Debug", "Release"):
        if scope == "proj":
            opts = dict(
                SDKROOT="iphoneos",
                IPHONEOS_DEPLOYMENT_TARGET="16.0",
                CLANG_ENABLE_OBJC_ARC="YES",
                CLANG_ENABLE_MODULES="YES",
                CLANG_CXX_LANGUAGE_STANDARD="c++17",
                CLANG_CXX_LIBRARY="libc++",
                GCC_C_LANGUAGE_STANDARD="gnu17",
                CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER="NO",
                ENABLE_USER_SCRIPT_SANDBOXING="NO",
                ENABLE_TESTABILITY="YES",
                GCC_OPTIMIZATION_LEVEL="1" if name == "Debug" else "2",
                OTHER_CPLUSPLUSFLAGS=['"$(inherited)"', '"-ffp-contract=off"'],
                ONLY_ACTIVE_ARCH="YES" if name == "Debug" else "NO",
                DEBUG_INFORMATION_FORMAT="dwarf"
                if name == "Debug"
                else "dwarf-with-dsym",
            )
        else:
            opts = dict(
                PRODUCT_NAME="KroSecret",
                PRODUCT_BUNDLE_IDENTIFIER="dev.krofullpower.KroSecret",
                CODE_SIGN_STYLE="Automatic",
                CURRENT_PROJECT_VERSION="1",
                MARKETING_VERSION="1.1",
                GENERATE_INFOPLIST_FILE="NO",
                INFOPLIST_FILE="Config/Info.plist",
                TARGETED_DEVICE_FAMILY="1",
                SUPPORTS_MACCATALYST="NO",
                SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD="NO",
                SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD="NO",
                SUPPORTED_PLATFORMS="iphoneos iphonesimulator",
                ASSETCATALOG_COMPILER_APPICON_NAME="AppIcon",
                HEADER_SEARCH_PATHS=[
                    "$(inherited)",
                    '"$(BUILT_PRODUCTS_DIR)/Python.framework/Headers"',
                ],
                FRAMEWORK_SEARCH_PATHS=["$(inherited)", '"$(PROJECT_DIR)/Vendor"'],
                GCC_PREPROCESSOR_DEFINITIONS=[
                    "$(inherited)",
                    "KRO_SOCIAL=" + str(int(dc)),
                ],
                OTHER_LDFLAGS=["$(inherited)", "-ObjC", "-lc++", "-lz"],
                LD_RUNPATH_SEARCH_PATHS=["$(inherited)", "@executable_path/Frameworks"],
            )
        ids.append(
            add(
                scope + name,
                "XCBuildConfiguration",
                name=name,
                buildSettings=opts,
                **({"baseConfigurationReference": keys} if scope == "app" else {}),
            )
        )
    return add(
        scope + "config",
        "XCConfigurationList",
        buildConfigurations=ids,
        defaultConfigurationIsVisible=0,
        defaultConfigurationName="Release",
    )


target = add(
    "native-app",
    "PBXNativeTarget",
    buildConfigurationList=config("app"),
    buildPhases=phases,
    buildRules=[],
    dependencies=[],
    name="KroSecret",
    productName="KroSecret",
    productReference=product,
    productType="com.apple.product-type.application",
)
proj = add(
    "project",
    "PBXProject",
    attributes={"LastUpgradeCheck": "1600"},
    buildConfigurationList=config("proj"),
    compatibilityVersion="Xcode 14.0",
    developmentRegion="ar",
    hasScannedForEncodings=0,
    knownRegions=["ar", "en", "Base"],
    mainGroup=group,
    productRefGroup=products,
    projectDirPath="",
    projectRoot="",
    targets=[target],
)
project = {
    "archiveVersion": 1,
    "classes": {},
    "objectVersion": 56,
    "objects": objects,
    "rootObject": proj,
}
(out / "project.pbxproj").write_text("// !$*UTF8*$!\n" + encode(project) + "\n")
scheme_dir = out / "xcshareddata/xcschemes"
scheme_dir.mkdir(parents=True, exist_ok=True)
(scheme_dir / "KroSecret.xcscheme").write_text(
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<Scheme LastUpgradeVersion="1600" version="1.7">\n'
    '  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">\n'
    '    <BuildActionEntries>\n'
    '      <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">\n'
    f'        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="KroSecret.app" BlueprintName="KroSecret" ReferencedContainer="container:KroSecret.xcodeproj"/>\n'
    "      </BuildActionEntry>\n"
    "    </BuildActionEntries>\n"
    "  </BuildAction>\n"
    '  <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">\n'
    "    <Testables/>\n"
    "  </TestAction>\n"
    '  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">\n'
    '    <BuildableProductRunnable runnableDebuggingMode="0">\n'
    f'      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="KroSecret.app" BlueprintName="KroSecret" ReferencedContainer="container:KroSecret.xcodeproj"/>\n'
    "    </BuildableProductRunnable>\n"
    "  </LaunchAction>\n"
    '  <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">\n'
    '    <BuildableProductRunnable runnableDebuggingMode="0">\n'
    f'      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="KroSecret.app" BlueprintName="KroSecret" ReferencedContainer="container:KroSecret.xcodeproj"/>\n'
    "    </BuildableProductRunnable>\n"
    "  </ProfileAction>\n"
    "  <AnalyzeAction buildConfiguration=\"Debug\"/>\n"
    '  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>\n'
    "</Scheme>\n"
)
print("KroSecret.xcodeproj · iPhone · Discord SDK " + ("on" if dc else "off"))
