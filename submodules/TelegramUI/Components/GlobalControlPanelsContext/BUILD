load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")
load(
    "@build_bazel_rules_apple//apple:resources.bzl",
    "apple_resource_bundle",
)
load("//build-system/bazel-utils:plist_fragment.bzl",
    "plist_fragment",
)

filegroup(
    name = "GlobalControlPanelsContextLocalizationResources",
    srcs = glob([
        "Resources/**/*.xcstrings",
    ]),
    visibility = ["//visibility:private"],
)

plist_fragment(
    name = "GlobalControlPanelsContextResourcesBundleInfoPlist",
    extension = "plist",
    template =
    """
    <key>CFBundleIdentifier</key>
    <string>org.telegram.GlobalControlPanelsContextResourcesBundle</string>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleName</key>
    <string>GlobalControlPanelsContextResourcesBundle</string>
    """
)

apple_resource_bundle(
    name = "GlobalControlPanelsContextResourcesBundle",
    infoplists = [
        ":GlobalControlPanelsContextResourcesBundleInfoPlist",
    ],
    resources = [
        ":GlobalControlPanelsContextLocalizationResources",
    ],
)

swift_library(
    name = "GlobalControlPanelsContext",
    module_name = "GlobalControlPanelsContext",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    data = [
        ":GlobalControlPanelsContextResourcesBundle",
    ],
    deps = [
        "//submodules/SSignalKit/SwiftSignalKit",
        "//submodules/TelegramCore",
        "//submodules/AccountContext",
        "//submodules/Firebase",
        "//submodules/TelegramNotices",
        "//submodules/TelegramUIPreferences",
        "//submodules/TelegramCallsUI",
        "//submodules/Display",
        "//submodules/UndoUI",
    ],
    visibility = [
        "//visibility:public",
    ],
)
