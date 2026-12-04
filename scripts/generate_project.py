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
testpath='NativeValidation/Tests/TypographyTests.swift'
tr=add('test-ref',f'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {q("../"+testpath)}; sourceTree = SOURCE_ROOT;')
tb=add('test-build',f'isa = PBXBuildFile; fileRef = {tr};')
tp=add('test-product','isa = PBXFileReference; explicitFileType = wrapper.cfbundle; path = MOVATypographyTests.xctest; sourceTree = BUILT_PRODUCTS_DIR;')
ur=add('ui-ref', 'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "../NativeValidation/UITests/PrimaryButtonTapTests.swift"; sourceTree = SOURCE_ROOT;')
ub=add('ui-build',f'isa = PBXBuildFile; fileRef = {ur};')
up=add('ui-product','isa = PBXFileReference; explicitFileType = wrapper.cfbundle; path = MOVAButtonTests.xctest; sourceTree = BUILT_PRODUCTS_DIR;')
add('group','isa = PBXGroup; children = ('+','.join(refs+[tr,ur,uid('products')])+'); sourceTree = "<group>";')
add('products',f'isa = PBXGroup; children = ({product},{tp},{up}); name = Products; sourceTree = "<group>";')
add('sources','isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ('+','.join(builds)+'); runOnlyForDeploymentPostprocessing = 0;')
add('resources',f'isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({ab}); runOnlyForDeploymentPostprocessing = 0;')
add('frameworks','isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('target',f'isa = PBXNativeTarget; buildConfigurationList = {uid("target-configs")}; buildPhases = ({uid("sources")},{uid("frameworks")},{uid("resources")}); buildRules = (); dependencies = (); name = MOVA; productName = MOVA; productReference = {product}; productType = "com.apple.product-type.application";')
add('test-sources',f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({tb}); runOnlyForDeploymentPostprocessing = 0;')
add('test-frameworks','isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('test-proxy',f'isa = PBXContainerItemProxy; containerPortal = {uid("project")}; proxyType = 1; remoteGlobalIDString = {uid("target")}; remoteInfo = MOVA;')
add('test-dependency',f'isa = PBXTargetDependency; target = {uid("target")}; targetProxy = {uid("test-proxy")};')
add('test-target',f'isa = PBXNativeTarget; buildConfigurationList = {uid("tests-configs")}; buildPhases = ({uid("test-sources")},{uid("test-frameworks")}); buildRules = (); dependencies = ({uid("test-dependency")}); name = MOVATypographyTests; productName = MOVATypographyTests; productReference = {tp}; productType = "com.apple.product-type.bundle.unit-test";')
add('ui-sources',f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({ub}); runOnlyForDeploymentPostprocessing = 0;')
add('ui-frameworks','isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('ui-target',f'isa = PBXNativeTarget; buildConfigurationList = {uid("ui-configs")}; buildPhases = ({uid("ui-sources")},{uid("ui-frameworks")}); buildRules = (); dependencies = ({uid("test-dependency")}); name = MOVAButtonTests; productName = MOVAButtonTests; productReference = {up}; productType = "com.apple.product-type.bundle.ui-testing";')
for config in ['Debug','Release']:
 add('ui-'+config,f'isa = XCBuildConfiguration; buildSettings = {{ PRODUCT_BUNDLE_IDENTIFIER = design.xihe.mova.buttontests; PRODUCT_NAME = MOVAButtonTests; SWIFT_VERSION = 5.0; IPHONEOS_DEPLOYMENT_TARGET = 17.0; TARGETED_DEVICE_FAMILY = "1,2"; GENERATE_INFOPLIST_FILE = YES; CODE_SIGN_STYLE = Automatic; TEST_TARGET_NAME = MOVA; SWIFT_OPTIMIZATION_LEVEL = "-Onone"; }}; name = {config};')
for config in ['Debug','Release']:
 add('project-'+config,f'isa = XCBuildConfiguration; buildSettings = {{ CLANG_ENABLE_MODULES = YES; SDKROOT = iphoneos; IPHONEOS_DEPLOYMENT_TARGET = 17.0; }}; name = {config};')
 add('target-'+config,f'isa = XCBuildConfiguration; buildSettings = {{ PRODUCT_BUNDLE_IDENTIFIER = design.xihe.mova; PRODUCT_NAME = MOVA; SWIFT_VERSION = 5.0; IPHONEOS_DEPLOYMENT_TARGET = 17.0; TARGETED_DEVICE_FAMILY = "1,2"; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_UILaunchScreen_Generation = YES; INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES; INFOPLIST_KEY_UISupportedInterfaceOrientations = "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"; "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad" = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"; ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon; CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 5; MARKETING_VERSION = 0.2.1; ENABLE_TESTABILITY = YES; SWIFT_ACTIVE_COMPILATION_CONDITIONS = {q("DEBUG" if config=="Debug" else "")}; SWIFT_OPTIMIZATION_LEVEL = {q("-Onone" if config=="Debug" else "-O")}; }}; name = {config};')
for config in ['Debug','Release']:
 add('tests-'+config,f'isa = XCBuildConfiguration; buildSettings = {{ PRODUCT_BUNDLE_IDENTIFIER = design.xihe.mova.typographytests; PRODUCT_NAME = MOVATypographyTests; SWIFT_VERSION = 5.0; IPHONEOS_DEPLOYMENT_TARGET = 17.0; TARGETED_DEVICE_FAMILY = "1,2"; GENERATE_INFOPLIST_FILE = YES; CODE_SIGN_STYLE = Automatic; TEST_HOST = "$(BUILT_PRODUCTS_DIR)/MOVA.app/MOVA"; BUNDLE_LOADER = "$(TEST_HOST)"; SWIFT_OPTIMIZATION_LEVEL = "-Onone"; }}; name = {config};')
for name in ['project','target','tests','ui']:
 add(name+'-configs',f'isa = XCConfigurationList; buildConfigurations = ({uid(name+"-Debug")},{uid(name+"-Release")}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
add('project',f'isa = PBXProject; attributes = {{ LastUpgradeCheck = 1600; }}; buildConfigurationList = {uid("project-configs")}; compatibilityVersion = "Xcode 14.0"; developmentRegion = zh-Hans; hasScannedForEncodings = 0; knownRegions = (en, "zh-Hans", Base); mainGroup = {uid("group")}; productRefGroup = {uid("products")}; projectDirPath = ""; projectRoot = ""; targets = ({uid("target")},{uid("test-target")},{uid("ui-target")});')
(out/'project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+f'\n}}; rootObject = {uid("project")}; }}\n')
scheme=out/'xcshareddata/xcschemes';scheme.mkdir(parents=True,exist_ok=True)
(scheme/'MOVA.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3"><BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="MOVA.app" BlueprintName="MOVA" ReferencedContainer="container:MOVA.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction><TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables><TestableReference skipped="NO"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('test-target')}" BuildableName="MOVATypographyTests.xctest" BlueprintName="MOVATypographyTests" ReferencedContainer="container:MOVA.xcodeproj"/></TestableReference><TestableReference skipped="NO"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('ui-target')}" BuildableName="MOVAButtonTests.xctest" BlueprintName="MOVAButtonTests" ReferencedContainer="container:MOVA.xcodeproj"/></TestableReference></Testables></TestAction><LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="MOVA.app" BlueprintName="MOVA" ReferencedContainer="container:MOVA.xcodeproj"/></BuildableProductRunnable></LaunchAction><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/></Scheme>''')
print('Generated Xcode project:',len(sources),'Swift files')
