#!/usr/bin/env python3
"""
Generate WigPlay.xcodeproj/project.pbxproj for the WigPlay iOS app + widget.

The project is derived from the on-disk layout so it stays correct as source
files are added:

  WigPlay/          -> compiled into the app target
  WigPlayWidget/    -> compiled into the widget extension target
  WigPlayShared/**  -> compiled into BOTH targets (shared game logic)

Run:  python3 tools/gen_xcodeproj.py
"""
import os
import glob
import uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT_NAME = "WigPlay"
APP_TARGET = "WigPlay"
WIDGET_TARGET = "WigPlayWidget"

_used = set()


def new_id(prefix="X"):
    while True:
        i = prefix + uuid.uuid4().hex[:23].upper()
        if i not in _used:
            _used.add(i)
            return i


def rel(path):
    return os.path.relpath(path, ROOT).replace("\\", "/")


# ---------------------------------------------------------------------------
# Gather sources
# ---------------------------------------------------------------------------
app_swift = sorted(glob.glob(os.path.join(ROOT, "WigPlay", "*.swift")))
widget_swift = sorted(glob.glob(os.path.join(ROOT, "WigPlayWidget", "*.swift")))
shared_swift = sorted(
    glob.glob(os.path.join(ROOT, "WigPlayShared", "**", "*.swift"), recursive=True)
)
app_plist = os.path.join(ROOT, "WigPlay", "Info.plist")
app_ent = os.path.join(ROOT, "WigPlay", "WigPlay.entitlements")
widget_plist = os.path.join(ROOT, "WigPlayWidget", "Info.plist")
widget_ent = os.path.join(ROOT, "WigPlayWidget", "WigPlayWidget.entitlements")

# ---------------------------------------------------------------------------
# Object IDs
# ---------------------------------------------------------------------------
root_id = new_id("A")
group_root = new_id("G")
group_app = new_id("G")
group_widget = new_id("G")
group_shared = new_id("G")
group_products = new_id("G")

app_product_ref = new_id("P")
widget_product_ref = new_id("P")
app_target_id = new_id("T")
widget_target_id = new_id("T")

app_sources_phase = new_id("B")
app_embed_phase = new_id("B")
widget_sources_phase = new_id("B")

app_dep_id = new_id("D")
app_dep_proxy = new_id("X")

proj_config_list = new_id("C")
app_config_list = new_id("C")
widget_config_list = new_id("C")

file_refs = {}
build_files = {}


def file_ref(path, filetype):
    if path not in file_refs:
        file_refs[path] = (new_id("F"), filetype)
    return file_refs[path][0]


def build_file(path, target_key):
    key = (path, target_key)
    if key not in build_files:
        build_files[key] = new_id("S")
    return build_files[key]


# Register file references
for p in app_swift:
    file_ref(p, "sourcecode.swift")
for p in widget_swift:
    file_ref(p, "sourcecode.swift")
for p in shared_swift:
    file_ref(p, "sourcecode.swift")
file_ref(app_plist, "text.plist.xml")
file_ref(app_ent, "text.plist.entitlements")
file_ref(widget_plist, "text.plist.xml")
file_ref(widget_ent, "text.plist.entitlements")

# Build files (shared compiled into both targets)
app_build_ids = [build_file(p, "app") for p in app_swift + shared_swift]
widget_build_ids = [build_file(p, "widget") for p in widget_swift + shared_swift]
embed_build_id = new_id("S")

# ---------------------------------------------------------------------------
# Build settings
# ---------------------------------------------------------------------------
def project_settings(release):
    s = {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "CLANG_ANALYZER_NONNULL": "YES",
        "CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION": "YES_AGGRESSIVE",
        "CLANG_CXX_LANGUAGE_STANDARD": '"gnu++20"',
        "CLANG_ENABLE_MODULES": "YES",
        "CLANG_ENABLE_OBJC_ARC": "YES",
        "CLANG_ENABLE_OBJC_WEAK": "YES",
        "CLANG_WARN_BOOL_CONVERSION": "YES",
        "CLANG_WARN_DOCUMENTATION_COMMENTS": "YES",
        "CLANG_WARN_UNGUARDED_AVAILABILITY": "YES_AGGRESSIVE",
        "COPY_PHASE_STRIP": "NO",
        "ENABLE_STRICT_OBJC_MSGSEND": "YES",
        "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
        "GCC_C_LANGUAGE_STANDARD": "gnu17",
        "GCC_DYNAMIC_NO_PIC": "NO",
        "GCC_NO_COMMON_BLOCKS": "YES",
        "GCC_WARN_64_TO_32_BIT_CONVERSION": "YES",
        "GCC_WARN_ABOUT_RETURN_TYPE": "YES_ERROR",
        "GCC_WARN_UNDECLARED_SELECTOR": "YES",
        "GCC_WARN_UNINITIALIZED_AUTOS": "YES_AGGRESSIVE",
        "GCC_WARN_UNUSED_FUNCTION": "YES",
        "GCC_WARN_UNUSED_VARIABLE": "YES",
        "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE" if not release else "NO",
        "MTL_FAST_MATH": "YES",
        "ONLY_ACTIVE_ARCH": "YES" if not release else "NO",
        "SDKROOT": "iphoneos",
        "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1",
        "CODE_SIGN_STYLE": "Automatic",
    }
    if release:
        s["DEBUG_INFORMATION_FORMAT"] = '"dwarf-with-dsym"'
        s["GCC_OPTIMIZATION_LEVEL"] = "s"
        s["SWIFT_ACTIVE_COMPILATION_CONDITIONS"] = '"$(inherited)"'
        s["SWIFT_OPTIMIZATION_LEVEL"] = '"-O"'
        s["SWIFT_COMPILATION_MODE"] = "wholemodule"
        s["VALIDATE_PRODUCT"] = "YES"
    else:
        s["DEBUG_INFORMATION_FORMAT"] = "dwarf"
        s["GCC_OPTIMIZATION_LEVEL"] = "0"
        s["GCC_PREPROCESSOR_DEFINITIONS"] = "( 'DEBUG=1', '$(inherited)' )"
        s["SWIFT_ACTIVE_COMPILATION_CONDITIONS"] = '"DEBUG $(inherited)"'
        s["SWIFT_OPTIMIZATION_LEVEL"] = '"-Onone"'
    return s


def app_settings():
    return {
        "CODE_SIGN_ENTITLEMENTS": "WigPlay/WigPlay.entitlements",
        "ENABLE_BITCODE": "NO",
        "INFOPLIST_FILE": "WigPlay/Info.plist",
        "LD_RUNPATH_SEARCH_PATHS": "( '$(inherited)', '@executable_path/Frameworks' )",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.wigplay.WigPlay",
        "PRODUCT_NAME": '"$(TARGET_NAME)"',
        "SWIFT_EMIT_LOC_STRINGS": "YES",
        "TARGETED_DEVICE_FAMILY": "1",
    }


def widget_settings():
    return {
        "CODE_SIGN_ENTITLEMENTS": "WigPlayWidget/WigPlayWidget.entitlements",
        "ENABLE_BITCODE": "NO",
        "INFOPLIST_FILE": "WigPlayWidget/Info.plist",
        "LD_RUNPATH_SEARCH_PATHS": "( '$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks' )",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.wigplay.WigPlay.WigplayWidget",
        "PRODUCT_NAME": '"$(TARGET_NAME)"',
        "SKIP_INSTALL": "YES",
        "SWIFT_EMIT_LOC_STRINGS": "YES",
        "TARGETED_DEVICE_FAMILY": "1",
    }


def fmt_settings(d):
    lines = []
    for k in sorted(d.keys()):
        v = d[k]
        lines.append("\t\t\t\t%s = %s;" % (k, v))
    return "\n".join(lines)


proj_debug_id = new_id("C")
proj_release_id = new_id("C")
app_debug_id = new_id("C")
app_release_id = new_id("C")
widget_debug_id = new_id("C")
widget_release_id = new_id("C")

# ---------------------------------------------------------------------------
# Emit objects
# ---------------------------------------------------------------------------
objs = []


def ref_entry(path, filetype):
    rid = file_refs[path][0]
    name = os.path.basename(path)
    return '%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = %s; path = "%s"; sourceTree = "<group>"; };' % (
        rid, name, filetype, rel(path),
    )


def product_entry(rid, name, filetype):
    return '%s /* %s */ = {isa = PBXFileReference; explicitFileType = %s; path = "%s"; sourceTree = BUILT_PRODUCTS_DIR; };' % (
        rid, name, filetype, name,
    )


# File references
for p in app_swift + widget_swift + shared_swift:
    objs.append(ref_entry(p, "sourcecode.swift"))
objs.append(ref_entry(app_plist, "text.plist.xml"))
objs.append(ref_entry(app_ent, "text.plist.entitlements"))
objs.append(ref_entry(widget_plist, "text.plist.xml"))
objs.append(ref_entry(widget_ent, "text.plist.entitlements"))
objs.append(product_entry(app_product_ref, "WigPlay.app", "wrapper.application"))
objs.append(product_entry(widget_product_ref, "WigPlayWidget.appex", "wrapper.app-extension"))

# Build files
for (p, _tk), bid in build_files.items():
    rid = file_refs[p][0]
    name = os.path.basename(p)
    objs.append('%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };' % (bid, name, rid, name))
objs.append(
    '%s /* WigPlayWidget.appex in Embed App Extensions */ = {isa = PBXBuildFile; fileRef = %s /* WigPlayWidget.appex */; settings = {ATTRIBUTES = (RemoveHeadersOnCopy, ); }; };'
    % (embed_build_id, widget_product_ref)
)

# Groups
def group_entry(gid, name, children):
    child_str = ",\n\t\t\t\t".join(children)
    if name:
        return '%s /* %s */ = {\n\t\t\t\tisa = PBXGroup;\n\t\t\t\tchildren = (\n\t\t\t\t%s,\n\t\t\t);\n\t\t\t\tsourceTree = "<group>";\n\t\t\t\tname = %s;\n\t\t\t};' % (
            gid, name, child_str, name,
        )
    return '%s = {\n\t\t\t\tisa = PBXGroup;\n\t\t\t\tchildren = (\n\t\t\t\t%s,\n\t\t\t);\n\t\t\t\tsourceTree = "<group>";\n\t\t\t};' % (
        gid, child_str,
    )


app_children = [file_refs[p][0] for p in app_swift] + [file_refs[app_plist][0], file_refs[app_ent][0]]
widget_children = [file_refs[p][0] for p in widget_swift] + [file_refs[widget_plist][0], file_refs[widget_ent][0]]
shared_children = [file_refs[p][0] for p in shared_swift]
product_children = [app_product_ref, widget_product_ref]

objs.append(group_entry(group_app, "WigPlay", app_children))
objs.append(group_entry(group_widget, "WigPlayWidget", widget_children))
objs.append(group_entry(group_shared, "WigPlayShared", shared_children))
objs.append(group_entry(group_products, "Products", product_children))
objs.append(group_entry(group_root, None, [group_app, group_widget, group_shared, group_products]))

# Build phases
def sources_phase(pid, ids):
    items = ",\n\t\t\t\t\t".join(ids)
    return '%s /* Sources */ = {\n\t\t\t\tisa = PBXSourcesBuildPhase;\n\t\t\t\tbuildActionMask = 2147483647;\n\t\t\t\tfiles = (\n\t\t\t\t\t%s,\n\t\t\t\t);\n\t\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t\t};' % (
        pid, items,
    )


objs.append(sources_phase(app_sources_phase, app_build_ids))
objs.append(sources_phase(widget_sources_phase, widget_build_ids))

objs.append(
    '%s /* Embed App Extensions */ = {\n\t\t\t\tisa = PBXCopyFilesBuildPhase;\n\t\t\t\tbuildActionMask = 2147483647;\n\t\t\t\tdstPath = "";\n\t\t\t\tdstSubfolderSpec = 13;\n\t\t\t\tfiles = (\n\t\t\t\t\t%s /* WigPlayWidget.appex in Embed App Extensions */,\n\t\t\t\t);\n\t\t\t\tname = "Embed App Extensions";\n\t\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t\t};'
    % (app_embed_phase, embed_build_id)
)

# Targets
objs.append(
    '%s /* %s */ = {\n\t\t\t\tisa = PBXNativeTarget;\n\t\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget "%s" */;\n\t\t\t\tbuildPhases = (\n\t\t\t\t\t%s /* Sources */,\n\t\t\t\t\t%s /* Embed App Extensions */,\n\t\t\t\t);\n\t\t\t\tbuildRules = (\n\t\t\t\t);\n\t\t\t\tdependencies = (\n\t\t\t\t\t%s /* PBXTargetDependency */,\n\t\t\t\t);\n\t\t\t\tname = %s;\n\t\t\t\tproductName = %s;\n\t\t\t\tproductReference = %s /* WigPlay.app */;\n\t\t\t\tproductType = "com.apple.product-type.application";\n\t\t\t};'
    % (app_target_id, APP_TARGET, app_config_list, APP_TARGET, app_sources_phase, app_embed_phase, app_dep_id, APP_TARGET, APP_TARGET, app_product_ref)
)
objs.append(
    '%s /* %s */ = {\n\t\t\t\tisa = PBXNativeTarget;\n\t\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget "%s" */;\n\t\t\t\tbuildPhases = (\n\t\t\t\t\t%s /* Sources */,\n\t\t\t\t);\n\t\t\t\tbuildRules = (\n\t\t\t\t);\n\t\t\t\tdependencies = (\n\t\t\t\t);\n\t\t\t\tname = %s;\n\t\t\t\tproductName = %s;\n\t\t\t\tproductReference = %s /* WigPlayWidget.appex */;\n\t\t\t\tproductType = "com.apple.product-type.app-extension";\n\t\t\t};'
    % (widget_target_id, WIDGET_TARGET, widget_config_list, WIDGET_TARGET, widget_sources_phase, WIDGET_TARGET, WIDGET_TARGET, widget_product_ref)
)

# Dependency + proxy
objs.append(
    '%s /* PBXTargetDependency */ = {\n\t\t\t\tisa = PBXTargetDependency;\n\t\t\t\ttarget = %s /* %s */;\n\t\t\t\ttargetProxy = %s /* PBXContainerItemProxy */;\n\t\t\t};'
    % (app_dep_id, widget_target_id, WIDGET_TARGET, app_dep_proxy)
)
objs.append(
    '%s /* PBXContainerItemProxy */ = {\n\t\t\t\tisa = PBXContainerItemProxy;\n\t\t\t\tcontainerPortal = %s /* Project object */;\n\t\t\t\tproxyType = 1;\n\t\t\t\tremoteGlobalIDString = %s /* %s */;\n\t\t\t\tremoteInfo = %s;\n\t\t\t};'
    % (app_dep_proxy, root_id, widget_target_id, WIDGET_TARGET, WIDGET_TARGET)
)

# Config lists
def config_list(clid, debug_id, release_id, owner):
    return '%s /* Build configuration list for %s */ = {\n\t\t\t\tisa = XCConfigurationList;\n\t\t\t\tbuildConfigurations = (\n\t\t\t\t\t%s /* Debug */,\n\t\t\t\t\t%s /* Release */,\n\t\t\t\t);\n\t\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\t\tdefaultConfigurationName = Release;\n\t\t\t};' % (
        clid, owner, debug_id, release_id,
    )


objs.append(config_list(proj_config_list, proj_debug_id, proj_release_id, "PBXProject"))
objs.append(config_list(app_config_list, app_debug_id, app_release_id, "PBXNativeTarget"))
objs.append(config_list(widget_config_list, widget_debug_id, widget_release_id, "PBXNativeTarget"))

# Configurations
def config_entry(cid, name, settings):
    return '%s /* %s */ = {\n\t\t\t\tisa = XCBuildConfiguration;\n\t\t\t\tbuildSettings = {\n%s\n\t\t\t\t};\n\t\t\t\tname = %s;\n\t\t\t};' % (
        cid, name, fmt_settings(settings), name,
    )


objs.append(config_entry(proj_debug_id, "Debug", project_settings(False)))
objs.append(config_entry(proj_release_id, "Release", project_settings(True)))
objs.append(config_entry(app_debug_id, "Debug", app_settings()))
objs.append(config_entry(app_release_id, "Release", app_settings()))
objs.append(config_entry(widget_debug_id, "Debug", widget_settings()))
objs.append(config_entry(widget_release_id, "Release", widget_settings()))

# Project
objs.append(
    '%s /* Project object */ = {\n\t\t\t\tisa = PBXProject;\n\t\t\t\tattributes = {\n\t\t\t\t\tBuildIndependentTargetsInParallel = 1;\n\t\t\t\t\tLastUpgradeCheck = 1500;\n\t\t\t\t\tTargetAttributes = {\n\t\t\t\t\t\t%s = { CreatedOnToolsVersion = 15.0; };\n\t\t\t\t\t\t%s = { CreatedOnToolsVersion = 15.0; };\n\t\t\t\t\t};\n\t\t\t\t};\n\t\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXProject */;\n\t\t\t\tcompatibilityVersion = "Xcode 14.0";\n\t\t\t\tdevelopmentRegion = en;\n\t\t\t\thasScannedForEncodings = 0;\n\t\t\t\tknownRegions = (\n\t\t\t\t\ten,\n\t\t\t\t\tBase,\n\t\t\t\t);\n\t\t\t\tmainGroup = %s;\n\t\t\t\tproductRefGroup = %s /* Products */;\n\t\t\t\tprojectDirPath = "";\n\t\t\t\tprojectRoot = "";\n\t\t\t\ttargets = (\n\t\t\t\t\t%s /* %s */,\n\t\t\t\t\t%s /* %s */,\n\t\t\t\t);\n\t\t\t};'
    % (
        root_id,
        app_target_id,
        widget_target_id,
        proj_config_list,
        group_root,
        group_products,
        app_target_id,
        APP_TARGET,
        widget_target_id,
        WIDGET_TARGET,
    )
)

# ---------------------------------------------------------------------------
# Assemble
# ---------------------------------------------------------------------------
# Old-style plist: dictionary members are newline-separated and each ends in
# ';' (no commas between them). Arrays still use commas internally.
objects_body = "\n".join("\t\t" + o for o in objs)
pbxproj = (
    "// !$*UTF8*$!\n{\n"
    "\tarchiveVersion = 1;\n"
    "\tclasses = {\n"
    "\t};\n"
    "\tobjectVersion = 56;\n"
    "\tobjects = {\n\n"
    + objects_body
    + "\n\n\t};\n"
    "\trootObject = %s /* Project object */;\n"
    "}\n" % root_id
)

out_dir = os.path.join(ROOT, "WigPlay.xcodeproj")
os.makedirs(out_dir, exist_ok=True)
out_path = os.path.join(out_dir, "project.pbxproj")
with open(out_path, "w", encoding="utf-8") as f:
    f.write(pbxproj)

print("Wrote", out_path)
print("app sources:", len(app_swift), "+ shared:", len(shared_swift))
print("widget sources:", len(widget_swift), "+ shared:", len(shared_swift))
