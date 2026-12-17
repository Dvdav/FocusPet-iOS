#!/usr/bin/env python3
"""Generate the small native Xcode project deterministically; no XcodeGen dependency."""
from __future__ import annotations

import hashlib
import json
import plistlib
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "FocusPet.xcodeproj"
TARGETS = {
    "FocusPet": {"bundle": "$(FOCUSPET_BUNDLE_BASE)", "app": True,
                 "sources": ["App/FocusPetApp.swift", "App/FocusViewModel.swift"]},
    "FocusMonitor": {"bundle": "$(FOCUSPET_BUNDLE_BASE).monitor", "app": False,
                     "point": "com.apple.deviceactivity.monitor-extension",
                     "principal": "FocusMonitor", "sources": ["Extensions/Monitor/FocusMonitor.swift"]},
    "FocusShieldConfig": {"bundle": "$(FOCUSPET_BUNDLE_BASE).shieldconfig", "app": False,
                          "point": "com.apple.ManagedSettingsUI.shield-configuration-service",
                          "principal": "FocusShieldConfiguration",
                          "sources": ["Extensions/ShieldConfiguration/FocusShieldConfiguration.swift"]},
    "FocusShieldAction": {"bundle": "$(FOCUSPET_BUNDLE_BASE).shieldaction", "app": False,
                          "point": "com.apple.ManagedSettings.shield-action-service",
                          "principal": "FocusShieldAction", "sources": ["Extensions/ShieldAction/FocusShieldAction.swift"]},
}
COMMON = ["Sources/FocusPetCore/FocusSession.swift", "Shared/AppConfiguration.swift",
          "Shared/GroupStateStore.swift", "Shared/ScreenTimeAdapters.swift", "Shared/SessionCoordinator.swift"]
ART = "Shared/FoxArtwork.swift"
ASSET = "App/Assets.xcassets"
OBJECTS: dict[str, dict] = {}


def oid(name: str) -> str:
    return hashlib.sha256(name.encode()).hexdigest()[:24].upper()


def obj(key: str, isa: str, **fields) -> str:
    identifier = oid(key)
    assert identifier not in OBJECTS
    OBJECTS[identifier] = {"isa": isa, **fields}
    return identifier


def plist(path: str, value: dict) -> None:
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(plistlib.dumps(value, sort_keys=False))


def quote(value):
    if isinstance(value, dict):
        return "{\n" + "".join(f"{quote(k)} = {quote(v)};\n" for k, v in value.items()) + "}"
    if isinstance(value, list):
        return "(\n" + "".join(f"{quote(v)},\n" for v in value) + ")"
    if isinstance(value, int):
        return str(value)
    return json.dumps(str(value), ensure_ascii=False)


def configs(name: str, settings: dict) -> str:
    refs = []
    for mode in ("Debug", "Release"):
        build = dict(settings)
        if name == "project":
            build.update({
                "SWIFT_OPTIMIZATION_LEVEL": "-Onone" if mode == "Debug" else "-O",
                "DEBUG_INFORMATION_FORMAT": "dwarf" if mode == "Debug" else "dwarf-with-dsym",
            })
            if mode == "Debug":
                build["SWIFT_ACTIVE_COMPILATION_CONDITIONS"] = "DEBUG"
                build["ENABLE_TESTABILITY"] = "YES"
        refs.append(obj(f"config:{name}:{mode}", "XCBuildConfiguration", buildSettings=build, name=mode))
    return obj(f"configlist:{name}", "XCConfigurationList", buildConfigurations=refs,
               defaultConfigurationIsVisible=0, defaultConfigurationName="Release")


def file_ref(path: str, kind: str) -> str:
    return obj(f"file:{path}", "PBXFileReference", lastKnownFileType=kind,
               name=Path(path).name, path=path, sourceTree="SOURCE_ROOT")


def main():
    OUT.mkdir(exist_ok=True)
    file_types: dict[str, str] = {}
    for name, spec in TARGETS.items():
        spec["all_sources"] = list(spec["sources"])
        if name != "FocusShieldConfig":
            spec["all_sources"] += COMMON
        if name in ("FocusPet", "FocusShieldConfig"):
            spec["all_sources"].append(ART)
        for source in spec["all_sources"]:
            assert (ROOT/source).is_file(), source
            file_types[source] = "sourcecode.swift"
        info_path = f"Config/{name}-Info.plist"
        ent_path = f"Config/{name}.entitlements"
        spec["info"], spec["entitlements"] = info_path, ent_path
        info = {
            "CFBundleDevelopmentRegion": "$(DEVELOPMENT_LANGUAGE)",
            "CFBundleDisplayName": "FocusPet" if spec["app"] else name,
            "CFBundleExecutable": "$(EXECUTABLE_NAME)",
            "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
            "CFBundleInfoDictionaryVersion": "6.0",
            "CFBundleName": "$(PRODUCT_NAME)",
            "CFBundlePackageType": "APPL" if spec["app"] else "XPC!",
            "CFBundleShortVersionString": "$(MARKETING_VERSION)",
            "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
            "FocusPetAppGroup": "$(FOCUSPET_APP_GROUP)",
        }
        if spec["app"]:
            info.update({"UILaunchScreen": {}, "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"]})
        else:
            info["NSExtension"] = {
                "NSExtensionPointIdentifier": spec["point"],
                "NSExtensionPrincipalClass": "$(PRODUCT_MODULE_NAME)." + spec["principal"]
            }
        plist(info_path, info)
        ent = {"com.apple.developer.family-controls": True}
        if name != "FocusShieldConfig":
            ent["com.apple.security.application-groups"] = ["$(FOCUSPET_APP_GROUP)"]
        plist(ent_path, ent)
        file_types[info_path] = "text.plist.xml"
        file_types[ent_path] = "text.plist.entitlements"
    file_types[ASSET] = "folder.assetcatalog"
    for path in file_types:
        assert (ROOT/path).exists(), path
    refs = {path: file_ref(path, kind) for path, kind in file_types.items()}
    product_refs = {}
    for name, spec in TARGETS.items():
        product_refs[name] = obj(f"product:{name}", "PBXFileReference",
                                 explicitFileType="wrapper.application" if spec["app"] else "wrapper.app-extension",
                                 includeInIndex=0, path=name + (".app" if spec["app"] else ".appex"),
                                 sourceTree="BUILT_PRODUCTS_DIR")
    products = obj("products", "PBXGroup", children=list(product_refs.values()), name="Products", sourceTree="<group>")
    groups = []
    for prefix, label in [("App/", "App"),("Sources/", "Domain"),("Shared/", "Shared"),
                          ("Extensions/", "Extensions"),("Config/", "Configuration")]:
        groups.append(obj(f"group:{label}", "PBXGroup", children=[r for p,r in refs.items() if p.startswith(prefix)],
                          name=label, sourceTree="<group>"))
    root_group = obj("main", "PBXGroup", children=groups + [products], sourceTree="<group>")
    project_id = oid("project")
    target_ids = {name: oid(f"target:{name}") for name in TARGETS}
    ext_names = [name for name, spec in TARGETS.items() if not spec["app"]]
    for name, spec in TARGETS.items():
        source_build_files = [obj(f"build:{name}:{p}", "PBXBuildFile", fileRef=refs[p]) for p in spec["all_sources"]]
        source_phase = obj(f"sources:{name}", "PBXSourcesBuildPhase", buildActionMask=2147483647,
                           files=source_build_files, runOnlyForDeploymentPostprocessing=0)
        frameworks = obj(f"frameworks:{name}", "PBXFrameworksBuildPhase", buildActionMask=2147483647,
                         files=[], runOnlyForDeploymentPostprocessing=0)
        resources = []
        if spec["app"]:
            resources.append(obj("build:app:assets", "PBXBuildFile", fileRef=refs[ASSET]))
        resource_phase = obj(f"resources:{name}", "PBXResourcesBuildPhase", buildActionMask=2147483647,
                             files=resources, runOnlyForDeploymentPostprocessing=0)
        phases = [source_phase, frameworks, resource_phase]
        dependencies = []
        if spec["app"]:
            embedded = []
            for ext in ext_names:
                proxy = obj(f"proxy:{ext}", "PBXContainerItemProxy", containerPortal=project_id,
                            proxyType=1, remoteGlobalIDString=target_ids[ext], remoteInfo=ext)
                dependencies.append(obj(f"dependency:{ext}", "PBXTargetDependency",
                                        target=target_ids[ext], targetProxy=proxy))
                embedded.append(obj(f"embed:{ext}", "PBXBuildFile", fileRef=product_refs[ext],
                                    settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]}))
            phases.append(obj("embed-phase", "PBXCopyFilesBuildPhase", buildActionMask=2147483647,
                              dstPath="", dstSubfolderSpec=13, files=embedded,
                              name="Embed App Extensions", runOnlyForDeploymentPostprocessing=0))
        settings = {
            "PRODUCT_BUNDLE_IDENTIFIER": spec["bundle"],
            "PRODUCT_NAME": "$(TARGET_NAME)",
            "INFOPLIST_FILE": spec["info"],
            "GENERATE_INFOPLIST_FILE": "NO",
            "CODE_SIGN_ENTITLEMENTS": spec["entitlements"],
            "CODE_SIGN_STYLE": "Automatic",
            "SKIP_INSTALL": "NO" if spec["app"] else "YES",
            "APPLICATION_EXTENSION_API_ONLY": "NO" if spec["app"] else "YES",
            "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks",
                                        "@executable_path/../../Frameworks"],
        }
        if spec["app"]:
            settings.update({"ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                             "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES"})
        obj(f"target:{name}", "PBXNativeTarget", buildConfigurationList=configs(name,settings),
            buildPhases=phases, buildRules=[], dependencies=dependencies, name=name,
            productName=name, productReference=product_refs[name],
            productType="com.apple.product-type.application" if spec["app"] else "com.apple.product-type.app-extension")
    project_config = configs("project", {
        "SDKROOT": "iphoneos", "IPHONEOS_DEPLOYMENT_TARGET": "18.0",
        "SWIFT_VERSION": "5.0", "TARGETED_DEVICE_FAMILY": "1",
        "CLANG_ENABLE_MODULES": "YES", "CURRENT_PROJECT_VERSION": "1", "MARKETING_VERSION": "0.1.0",
        "FOCUSPET_BUNDLE_BASE": "com.dvdav.focuspet.ios",
        "FOCUSPET_APP_GROUP": "group.com.dvdav.focuspet.ios",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
    })
    obj("project", "PBXProject", attributes={"LastSwiftUpdateCheck": "1600", "LastUpgradeCheck": "1600",
                                           "TargetAttributes": {tid: {"CreatedOnToolsVersion": "16.0", "ProvisioningStyle": "Automatic"} for tid in target_ids.values()}},
        buildConfigurationList=project_config, compatibilityVersion="Xcode 14.0",
        developmentRegion="en", hasScannedForEncodings=0, knownRegions=["en","Base"],
        mainGroup=root_group, productRefGroup=products, projectDirPath="", projectRoot="",
        targets=list(target_ids.values()))
    project = {"archiveVersion": 1, "classes": {}, "objectVersion": 56, "objects": OBJECTS, "rootObject": project_id}
    (OUT/"project.pbxproj").write_text("// !$*UTF8*$!\n"+quote(project)+"\n", encoding="utf-8")
    scheme_dir = OUT/"xcshareddata"/"xcschemes"
    scheme_dir.mkdir(parents=True,exist_ok=True)
    scheme = ET.Element("Scheme", LastUpgradeVersion="1600", version="1.7")
    build = ET.SubElement(scheme,"BuildAction",parallelizeBuildables="YES",buildImplicitDependencies="YES")
    entries = ET.SubElement(build,"BuildActionEntries")
    entry = ET.SubElement(entries,"BuildActionEntry",buildForTesting="YES",buildForRunning="YES",
                          buildForProfiling="YES",buildForArchiving="YES",buildForAnalyzing="YES")
    attrs = dict(BuildableIdentifier="primary",BlueprintIdentifier=target_ids["FocusPet"],
                 BuildableName="FocusPet.app",BlueprintName="FocusPet",ReferencedContainer="container:FocusPet.xcodeproj")
    ET.SubElement(entry,"BuildableReference",**attrs)
    ET.SubElement(scheme,"TestAction",buildConfiguration="Debug",selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB",
                  selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB")
    launch=ET.SubElement(scheme,"LaunchAction",buildConfiguration="Debug",selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB",
                         selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB",launchStyle="0",
                         useCustomWorkingDirectory="NO",ignoresPersistentStateOnLaunch="NO",debugDocumentVersioning="YES",
                         debugServiceExtension="internal",allowLocationSimulation="YES")
    runnable=ET.SubElement(launch,"BuildableProductRunnable",runnableDebuggingMode="0")
    ET.SubElement(runnable,"BuildableReference",**attrs)
    profile=ET.SubElement(scheme,"ProfileAction",buildConfiguration="Release",shouldUseLaunchSchemeArgsEnv="YES",
                          savedToolIdentifier="",useCustomWorkingDirectory="NO",debugDocumentVersioning="YES")
    runnable=ET.SubElement(profile,"BuildableProductRunnable",runnableDebuggingMode="0")
    ET.SubElement(runnable,"BuildableReference",**attrs)
    ET.SubElement(scheme,"AnalyzeAction",buildConfiguration="Debug")
    ET.SubElement(scheme,"ArchiveAction",buildConfiguration="Release",revealArchiveInOrganizer="YES")
    ET.indent(scheme)
    ET.ElementTree(scheme).write(scheme_dir/"FocusPet.xcscheme",encoding="utf-8",xml_declaration=True)
    print(f"Generated {OUT.name} with {len(TARGETS)} targets and {len(OBJECTS)} objects")


if __name__=="__main__":
    main()
