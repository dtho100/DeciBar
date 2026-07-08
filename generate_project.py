#!/usr/bin/env python3
"""Generates a valid Xcode project (project.pbxproj) for DecibelBar.

Scans the DecibelBar source tree, creating file references, build files, and a
group hierarchy that mirrors the folder layout, then emits an app target that
builds a macOS SwiftUI menu bar application.
"""
import os
import sys

ROOT = "/Users/sg/DecibelBar"
SRC_DIR = os.path.join(ROOT, "DecibelBar")
PROJECT_NAME = "DecibelBar"
BUNDLE_ID = "com.decibelbar.app"
DEPLOYMENT_TARGET = "15.0"
SWIFT_VERSION = "5.0"

# Deterministic 24-hex-char ID generator.
_counter = [0]
def uid():
    _counter[0] += 1
    return "DECB" + format(_counter[0], "020X")

swift_files = []   # (abs_path, rel_path)
asset_dirs = []    # (abs_path, rel_path) for .xcassets
plist_path = None
entitlements_path = None

for dirpath, dirnames, filenames in os.walk(SRC_DIR):
    # Do not descend into .xcassets; treat as a single reference.
    dirnames_copy = list(dirnames)
    for d in dirnames_copy:
        if d.endswith(".xcassets"):
            abs_p = os.path.join(dirpath, d)
            rel_p = os.path.relpath(abs_p, SRC_DIR)
            asset_dirs.append((abs_p, rel_p))
            dirnames.remove(d)
    for f in sorted(filenames):
        abs_p = os.path.join(dirpath, f)
        rel_p = os.path.relpath(abs_p, SRC_DIR)
        if f.endswith(".swift"):
            swift_files.append((abs_p, rel_p))
        elif f == "Info.plist":
            plist_path = rel_p
        elif f.endswith(".entitlements"):
            entitlements_path = rel_p

swift_files.sort(key=lambda x: x[1])

# --- Build the group tree from relative paths ---
class Node:
    def __init__(self, name):
        self.name = name
        self.children = {}   # name -> Node (dirs)
        self.files = []      # (fileref_id, filename, rel_path, kind)
        self.gid = uid()

root_node = Node(PROJECT_NAME)

def file_type(path):
    if path.endswith(".swift"): return "sourcecode.swift"
    if path.endswith(".xcassets"): return "folder.assetcatalog"
    if path.endswith(".plist"): return "text.plist.xml"
    if path.endswith(".entitlements"): return "text.plist.entitlements"
    return "text"

fileref_ids = {}   # rel_path -> fileref id
buildfile_ids = {} # rel_path -> buildfile id

def add_to_tree(rel_path, kind):
    parts = rel_path.split(os.sep)
    node = root_node
    for p in parts[:-1]:
        if p not in node.children:
            node.children[p] = Node(p)
        node = node.children[p]
    fid = uid()
    fileref_ids[rel_path] = fid
    node.files.append((fid, parts[-1], rel_path, kind))

for _, rel in swift_files:
    add_to_tree(rel, "source")
for _, rel in asset_dirs:
    add_to_tree(rel, "resource")
if plist_path:
    add_to_tree(plist_path, "plist")
if entitlements_path:
    add_to_tree(entitlements_path, "entitlements")

# Build files (sources + resources)
for _, rel in swift_files:
    buildfile_ids[rel] = uid()
for _, rel in asset_dirs:
    buildfile_ids[rel] = uid()

PRODUCT_REF = uid()
MAIN_GROUP = root_node.gid
PRODUCTS_GROUP = uid()
FRAMEWORKS_GROUP = uid()
TARGET_ID = uid()
PROJECT_ID = uid()
SOURCES_PHASE = uid()
RESOURCES_PHASE = uid()
FRAMEWORKS_PHASE = uid()
PROJ_CONFIG_LIST = uid()
TARGET_CONFIG_LIST = uid()
PROJ_DEBUG = uid()
PROJ_RELEASE = uid()
TARGET_DEBUG = uid()
TARGET_RELEASE = uid()

lines = []
def w(s=""): lines.append(s)

w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {")
w("\t};")
w("\tobjectVersion = 56;")
w("\tobjects = {")

# PBXBuildFile
w("\n/* Begin PBXBuildFile section */")
for _, rel in swift_files:
    w(f"\t\t{buildfile_ids[rel]} /* {os.path.basename(rel)} in Sources */ = {{isa = PBXBuildFile; fileRef = {fileref_ids[rel]} /* {os.path.basename(rel)} */; }};")
for _, rel in asset_dirs:
    w(f"\t\t{buildfile_ids[rel]} /* {os.path.basename(rel)} in Resources */ = {{isa = PBXBuildFile; fileRef = {fileref_ids[rel]} /* {os.path.basename(rel)} */; }};")
w("/* End PBXBuildFile section */")

# PBXFileReference
w("\n/* Begin PBXFileReference section */")
w(f'\t\t{PRODUCT_REF} /* {PROJECT_NAME}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {PROJECT_NAME}.app; sourceTree = BUILT_PRODUCTS_DIR; }};')
for rel, fid in fileref_ids.items():
    name = os.path.basename(rel)
    ft = file_type(rel)
    w(f'\t\t{fid} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ft}; path = "{name}"; sourceTree = "<group>"; }};')
w("/* End PBXFileReference section */")

# PBXFrameworksBuildPhase
w("\n/* Begin PBXFrameworksBuildPhase section */")
w(f"\t\t{FRAMEWORKS_PHASE} /* Frameworks */ = {{")
w("\t\t\tisa = PBXFrameworksBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXFrameworksBuildPhase section */")

# PBXGroup section
w("\n/* Begin PBXGroup section */")

def emit_group(node, is_root=False):
    if is_root:
        w(f"\t\t{node.gid} = {{")
    else:
        w(f"\t\t{node.gid} /* {node.name} */ = {{")
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    # subgroups first
    for cname in sorted(node.children.keys()):
        child = node.children[cname]
        w(f"\t\t\t\t{child.gid} /* {child.name} */,")
    # files
    for fid, fname, rel, kind in sorted(node.files, key=lambda x: x[1]):
        w(f"\t\t\t\t{fid} /* {fname} */,")
    if is_root:
        w(f"\t\t\t\t{PRODUCTS_GROUP} /* Products */,")
    w("\t\t\t);")
    if is_root:
        # Main group points at the source subdirectory so child paths resolve.
        w(f'\t\t\tpath = "{PROJECT_NAME}";')
        w("\t\t\tsourceTree = \"<group>\";")
    else:
        w(f'\t\t\tpath = "{node.name}";')
        w("\t\t\tsourceTree = \"<group>\";")
    w("\t\t};")
    for cname in sorted(node.children.keys()):
        emit_group(node.children[cname])

emit_group(root_node, is_root=True)

# Products group
w(f"\t\t{PRODUCTS_GROUP} /* Products */ = {{")
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f"\t\t\t\t{PRODUCT_REF} /* {PROJECT_NAME}.app */,")
w("\t\t\t);")
w("\t\t\tname = Products;")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
w("/* End PBXGroup section */")

# PBXNativeTarget
w("\n/* Begin PBXNativeTarget section */")
w(f"\t\t{TARGET_ID} /* {PROJECT_NAME} */ = {{")
w("\t\t\tisa = PBXNativeTarget;")
w(f"\t\t\tbuildConfigurationList = {TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget \"{PROJECT_NAME}\" */;")
w("\t\t\tbuildPhases = (")
w(f"\t\t\t\t{SOURCES_PHASE} /* Sources */,")
w(f"\t\t\t\t{FRAMEWORKS_PHASE} /* Frameworks */,")
w(f"\t\t\t\t{RESOURCES_PHASE} /* Resources */,")
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w("\t\t\t);")
w(f"\t\t\tname = {PROJECT_NAME};")
w(f"\t\t\tproductName = {PROJECT_NAME};")
w(f"\t\t\tproductReference = {PRODUCT_REF} /* {PROJECT_NAME}.app */;")
w("\t\t\tproductType = \"com.apple.product-type.application\";")
w("\t\t};")
w("/* End PBXNativeTarget section */")

# PBXProject
w("\n/* Begin PBXProject section */")
w(f"\t\t{PROJECT_ID} /* Project object */ = {{")
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {")
w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
w("\t\t\t\tLastSwiftUpdateCheck = 1600;")
w("\t\t\t\tLastUpgradeCheck = 1600;")
w("\t\t\t\tTargetAttributes = {")
w(f"\t\t\t\t\t{TARGET_ID} = {{")
w("\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;")
w("\t\t\t\t\t};")
w("\t\t\t\t};")
w("\t\t\t};")
w(f"\t\t\tbuildConfigurationList = {PROJ_CONFIG_LIST} /* Build configuration list for PBXProject \"{PROJECT_NAME}\" */;")
w("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
w("\t\t\tdevelopmentRegion = en;")
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (")
w("\t\t\t\ten,")
w("\t\t\t\tBase,")
w("\t\t\t);")
w(f"\t\t\tmainGroup = {MAIN_GROUP};")
w(f"\t\t\tproductRefGroup = {PRODUCTS_GROUP} /* Products */;")
w("\t\t\tprojectDirPath = \"\";")
w("\t\t\tprojectRoot = \"\";")
w("\t\t\ttargets = (")
w(f"\t\t\t\t{TARGET_ID} /* {PROJECT_NAME} */,")
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")

# PBXResourcesBuildPhase
w("\n/* Begin PBXResourcesBuildPhase section */")
w(f"\t\t{RESOURCES_PHASE} /* Resources */ = {{")
w("\t\t\tisa = PBXResourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for _, rel in asset_dirs:
    w(f"\t\t\t\t{buildfile_ids[rel]} /* {os.path.basename(rel)} in Resources */,")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXResourcesBuildPhase section */")

# PBXSourcesBuildPhase
w("\n/* Begin PBXSourcesBuildPhase section */")
w(f"\t\t{SOURCES_PHASE} /* Sources */ = {{")
w("\t\t\tisa = PBXSourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for _, rel in swift_files:
    w(f"\t\t\t\t{buildfile_ids[rel]} /* {os.path.basename(rel)} in Sources */,")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXSourcesBuildPhase section */")

# XCBuildConfiguration
w("\n/* Begin XCBuildConfiguration section */")

def proj_settings(debug):
    s = {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "YES",
        "CLANG_ANALYZER_NONNULL": "YES",
        "CLANG_ENABLE_MODULES": "YES",
        "CLANG_ENABLE_OBJC_ARC": "YES",
        "COPY_PHASE_STRIP": "NO",
        "ENABLE_STRICT_OBJC_MSGSEND": "YES",
        "GCC_C_LANGUAGE_STANDARD": "gnu17",
        "GCC_NO_COMMON_BLOCKS": "YES",
        "MACOSX_DEPLOYMENT_TARGET": DEPLOYMENT_TARGET,
        "SDKROOT": "macosx",
        "SWIFT_VERSION": SWIFT_VERSION,
    }
    if debug:
        s.update({
            "DEBUG_INFORMATION_FORMAT": "dwarf",
            "ENABLE_TESTABILITY": "YES",
            "GCC_DYNAMIC_NO_PIC": "NO",
            "GCC_OPTIMIZATION_LEVEL": "0",
            "GCC_PREPROCESSOR_DEFINITIONS": ["\"DEBUG=1\"", "\"$(inherited)\""],
            "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
            "ONLY_ACTIVE_ARCH": "YES",
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": ["DEBUG", "\"$(inherited)\""],
            "SWIFT_OPTIMIZATION_LEVEL": "\"-Onone\"",
        })
    else:
        s.update({
            "DEBUG_INFORMATION_FORMAT": "\"dwarf-with-dsym\"",
            "ENABLE_NS_ASSERTIONS": "NO",
            "MTL_ENABLE_DEBUG_INFO": "NO",
            "SWIFT_COMPILATION_MODE": "wholemodule",
        })
    return s

def target_settings():
    return {
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
        "CODE_SIGN_ENTITLEMENTS": (PROJECT_NAME + "/" + entitlements_path.replace(os.sep, "/")) if entitlements_path else "",
        "CODE_SIGN_STYLE": "Automatic",
        "COMBINE_HIDPI_IMAGES": "YES",
        "CURRENT_PROJECT_VERSION": "1",
        "ENABLE_HARDENED_RUNTIME": "YES",
        "ENABLE_PREVIEWS": "YES",
        "GENERATE_INFOPLIST_FILE": "YES",
        "INFOPLIST_FILE": (PROJECT_NAME + "/" + plist_path.replace(os.sep, "/")) if plist_path else "",
        "INFOPLIST_KEY_LSUIElement": "YES",
        "INFOPLIST_KEY_NSHumanReadableCopyright": "\"\"",
        "LD_RUNPATH_SEARCH_PATHS": "\"@executable_path/../Frameworks\"",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID,
        "PRODUCT_NAME": "\"$(TARGET_NAME)\"",
        "SWIFT_EMIT_LOC_STRINGS": "YES",
    }

def emit_config(cid, name, settings, is_target):
    w(f"\t\t{cid} /* {name} */ = {{")
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    for k in sorted(settings.keys()):
        v = settings[k]
        if v == "":
            continue
        if isinstance(v, list):
            w(f"\t\t\t\t{k} = (")
            for item in v:
                w(f"\t\t\t\t\t{item},")
            w("\t\t\t\t);")
        else:
            w(f"\t\t\t\t{k} = {v};")
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")

emit_config(PROJ_DEBUG, "Debug", proj_settings(True), False)
emit_config(PROJ_RELEASE, "Release", proj_settings(False), False)
emit_config(TARGET_DEBUG, "Debug", target_settings(), True)
emit_config(TARGET_RELEASE, "Release", target_settings(), True)
w("/* End XCBuildConfiguration section */")

# XCConfigurationList
w("\n/* Begin XCConfigurationList section */")
w(f"\t\t{PROJ_CONFIG_LIST} /* Build configuration list for PBXProject \"{PROJECT_NAME}\" */ = {{")
w("\t\t\tisa = XCConfigurationList;")
w("\t\t\tbuildConfigurations = (")
w(f"\t\t\t\t{PROJ_DEBUG} /* Debug */,")
w(f"\t\t\t\t{PROJ_RELEASE} /* Release */,")
w("\t\t\t);")
w("\t\t\tdefaultConfigurationIsVisible = 0;")
w("\t\t\tdefaultConfigurationName = Release;")
w("\t\t};")
w(f"\t\t{TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget \"{PROJECT_NAME}\" */ = {{")
w("\t\t\tisa = XCConfigurationList;")
w("\t\t\tbuildConfigurations = (")
w(f"\t\t\t\t{TARGET_DEBUG} /* Debug */,")
w(f"\t\t\t\t{TARGET_RELEASE} /* Release */,")
w("\t\t\t);")
w("\t\t\tdefaultConfigurationIsVisible = 0;")
w("\t\t\tdefaultConfigurationName = Release;")
w("\t\t};")
w("/* End XCConfigurationList section */")

w("\t};")
w(f"\trootObject = {PROJECT_ID} /* Project object */;")
w("}")

out_dir = os.path.join(ROOT, f"{PROJECT_NAME}.xcodeproj")
os.makedirs(out_dir, exist_ok=True)
with open(os.path.join(out_dir, "project.pbxproj"), "w") as f:
    f.write("\n".join(lines) + "\n")

print(f"Generated project.pbxproj with {len(swift_files)} swift files, {len(asset_dirs)} asset catalogs")
print(f"Info.plist: {plist_path}")
print(f"Entitlements: {entitlements_path}")
