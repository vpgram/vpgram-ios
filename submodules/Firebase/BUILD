load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

swift_library(
    name = "Firebase",
    module_name = "Firebase",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    deps = [
        "@swiftpkg_firebase_ios_sdk//:FirebaseAnalyticsWithoutAdIdSupport",
        "@swiftpkg_firebase_ios_sdk//:FirebaseRemoteConfig",
    ],
    visibility = [
        "//visibility:public",
    ],
)
