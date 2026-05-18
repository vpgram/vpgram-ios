load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

swift_library(
    name = "PacketTunnelWG",
    module_name = "PacketTunnelWG",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    data = [
        "PrivacyInfo.xcprivacy",
        "packetTunnelExtensionWG.entitlements",
    ],
    deps = [
        "//submodules/VpnSDK:VpnSDK",
        "@swiftpkg_tunnelkit//:TunnelKitWireGuard",
        "@swiftpkg_tunnelkit//:TunnelKitWireGuardAppExtension",
    ],
    visibility = [
        "//visibility:public",
    ],
)

filegroup(
    name = "BundleResources",
    srcs = [
        "PrivacyInfo.xcprivacy",
    ],
    visibility = [
        "//visibility:public",
    ],
)
