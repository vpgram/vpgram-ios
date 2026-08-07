// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "TelegramExternalPackages",
    dependencies: [
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "11.0.0"),
        .package(url: "git@github.com:ulta-plus/tunnelkit.git", exact: "6.5.4"),
        // TunnelKit depends on the same private package via HTTPS, so we pin it
        // directly here over SSH to make resolution work on authenticated machines.
        .package(url: "git@github.com:ulta-plus/wireguard-apple.git", exact: "2.0.1-vpnn"),
    ]
)
