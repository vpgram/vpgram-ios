load("//build-system/bazel-utils:unique_directories.bzl", "unique_directories")
load(
    "@build_bazel_rules_apple//apple:resources.bzl",
    "apple_resource_bundle",
)

private_headers = glob([
    "Sources/**/*.h",
])

filegroup(
    name = "RMIntroLocalizationResources",
    srcs = glob([
        "Sources/platform/ios/Localization/**/*.xcstrings",
    ]),
    visibility = ["//visibility:private"],
)

apple_resource_bundle(
    name = "RMIntroResourcesBundle",
    infoplists = [
        "Resources/RMIntroResourcesBundle-Info.plist",
    ],
    resources = [
        ":RMIntroLocalizationResources",
    ],
)

objc_library(
    name = "RMIntro",
    enable_modules = True,
    module_name = "RMIntro",
    srcs = glob([
        "Sources/**/*.m",
        "Sources/**/*.c",
    ]) + private_headers,
    hdrs = glob([
        "PublicHeaders/**/*.h",
    ]),
    includes = [
        "PublicHeaders",
    ],
    copts = [
        "-I{}/{}".format(package_name(), directory) for directory in unique_directories(private_headers)
    ] + [
        "-Werror",
        "-I{}/PublicHeaders/RMIntro".format(package_name()),
    ],
    deps = [
        "//submodules/LegacyComponents:LegacyComponents",
    ],
    data = [
        ":RMIntroResourcesBundle",
    ],
    sdk_frameworks = [
        "Foundation",
        "UIKit",
        "GLKit",
    ],
    visibility = [
        "//visibility:public",
    ],
)
