load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")
load(
    "@build_bazel_rules_apple//apple:resources.bzl",
    "apple_resource_bundle",
)

filegroup(
    name = "VpnSDKLocalizationResources",
    srcs = glob([
        "Config/*.json",
        "Resources/Localization/**/*.xcstrings",
        "Resources/Images/**/*.png",
        "Resources/Media/**/*.mp4",
    ]),
    visibility = ["//visibility:private"],
)

apple_resource_bundle(
    name = "VpnSDKResourcesBundle",
    infoplists = [
        "Resources/VpnSDKResourcesBundle-Info.plist",
    ],
    resources = [
        ":VpnSDKLocalizationResources",
    ],
)

swift_library(
    name = "VpnSDK",
    module_name = "VpnSDK",
    srcs = glob([
        "**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    data = [
        ":VpnSDKResourcesBundle",
    ],
    deps = [
        "//submodules/Firebase",
        "@swiftpkg_tunnelkit//:TunnelKit",
        "@swiftpkg_tunnelkit//:TunnelKitWireGuard",
    ],
    visibility = [
        "//visibility:public",
    ],
)
