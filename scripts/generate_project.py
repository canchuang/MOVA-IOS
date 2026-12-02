#!/usr/bin/env python3
"""Generate the signing-free Xcode build harness from the same SwiftPM sources."""
from pathlib import Path
import hashlib,json
root=Path(__file__).resolve().parents[1]
out=root/'NativeValidation'/'MOVA.xcodeproj';out.mkdir(parents=True,exist_ok=True)
def uid(s):return hashlib.sha1(s.encode()).hexdigest()[:24].upper()
def q(s):return json.dumps(str(s))
objects=[]
def add(k,body):objects.append(f'{uid(k)} = {{ {body} }};');return uid(k)
sources=sorted((root/'MOVA.swiftpm/Sources/AppModule').rglob('*.swift'))
refs=[];builds=[]
for f in sources:
 path=f.relative_to(root).as_posix();ref=add(path,f'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {q("../"+path)}; sourceTree = SOURCE_ROOT;');refs.append(ref)
 builds.append(add(path+'build',f'isa = PBXBuildFile; fileRef = {ref};'))
asset='MOVA.swiftpm/Sources/AppModule/Resources/Assets.xcassets'
ar=add(asset,f'isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {q("../"+asset)}; sourceTree = SOURCE_ROOT;');refs.append(ar)
ab=add('asset-build',f'isa = PBXBuildFile; fileRef = {ar};')
product=add('product','isa = PBXFileReference; explicitFileType = wrapper.application; path = MOVA.app; sourceTree = BUILT_PRODUCTS_DIR;')
add('group','isa = PBXGroup; children = ('+','.join(refs+[uid('products')])+'); sourceTree = "<group>";')
add('products',f'isa = PBXGroup; children = ({product}); name = Products; sourceTree = "<group>";')
add('sources','isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ('+','.join(builds)+'); runOnlyForDeploymentPostprocessing = 0;')
add('resources',f'isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({ab}); runOnlyForDeploymentPostprocessing = 0;')
add('frameworks','isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('target',f'isa = PBXNativeTarget; buildConfigurationList = {uid("target-configs")}; buildPhases = ({uid("sources")},{uid("frameworks")},{uid("resources")}); buildRules = (); dependencies = (); name = MOVA; productName = MOVA; productReference = {product}; productType = "com.apple.product-type.application";')
for config in ['Debug','Release']:
 add('project-'+config,f'isa = XCBuildConfiguration; buildSettings = {{ CLANG_ENABLE_MODULES = YES; SDKROOT = iphoneos; IPHONEOS_DEPLOYMENT_TARGET = 17.0; }}; name = {config};')
 add('target-'+config,f'isa = XCBuildConfiguration; buildSettings = {{ PRODUCT_BUNDLE_IDENTIFIER = design.xihe.mova; PRODUCT_NAME = MOVA; SWIFT_VERSION = 5.0; IPHONEOS_DEPLOYMENT_TARGET = 17.0; TARGETED_DEVICE_FAMILY = "1,2"; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_UILaunchScreen_Generation = YES; INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES; INFOPLIST_KEY_UISupportedInterfaceOrientations = "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"; "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad" = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"; ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon; CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 1; MARKETING_VERSION = 0.1.0; SWIFT_OPTIMIZATION_LEVEL = {q("-Onone" if config=="Debug" else "-O")}; }}; name = {config};')
for name in ['project','target']:
 add(name+'-configs',f'isa = XCConfigurationList; buildConfigurations = ({uid(name+"-Debug")},{uid(name+"-Release")}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
add('project',f'isa = PBXProject; attributes = {{ LastUpgradeCheck = 1600; }}; buildConfigurationList = {uid("project-configs")}; compatibilityVersion = "Xcode 14.0"; developmentRegion = zh-Hans; hasScannedForEncodings = 0; knownRegions = (en, "zh-Hans", Base); mainGroup = {uid("group")}; productRefGroup = {uid("products")}; projectDirPath = ""; projectRoot = ""; targets = ({uid("target")});')
(out/'project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+f'\n}}; rootObject = {uid("project")}; }}\n')
scheme=out/'xcshareddata/xcschemes';scheme.mkdir(parents=True,exist_ok=True)
(scheme/'MOVA.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3"><BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="MOVA.app" BlueprintName="MOVA" ReferencedContainer="container:MOVA.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction><LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="MOVA.app" BlueprintName="MOVA" ReferencedContainer="container:MOVA.xcodeproj"/></BuildableProductRunnable></LaunchAction><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/></Scheme>''')
print('Generated Xcode project:',len(sources),'Swift files')
