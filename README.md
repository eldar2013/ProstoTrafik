# ProstoTrafik

An iPhone VPN client project built around the official sing-box core (Libbox).

## Planned protocols

- VLESS, VMess, Trojan, Shadowsocks
- Hysteria2, TUIC, WireGuard

## Current implementation status

- SwiftUI application shell and initial share-link parser
- XcodeGen project definition
- Packet Tunnel Network Extension target
- Libbox tunnel runtime and iOS platform adapter
- GitHub Actions workflow that builds Libbox from SagerNet/sing-box and packages an **unsigned** device IPA

**This is still an integration-in-progress, not a verified working VPN release.** The app's current import model and UI are not yet fully connected to a complete sing-box JSON configuration generator or VPN manager. The simulator cannot run Packet Tunnel VPNs; a real-device test is required.

## Build in GitHub Actions

Push to `main` or run the iOS build workflow manually. The workflow:
1. Checks out the pinned sing-box source version.
2. Builds `Libbox.xcframework` on a macOS runner.
3. Generates the Xcode project using XcodeGen.
4. Builds for iPhoneOS without signing.
5. Uploads `ProstoTrafik-unsigned.ipa` as a workflow artifact.

Open the latest run at [GitHub Actions](https://github.com/eldar2013/ProstoTrafik/actions).

## Signing and iOS VPN entitlement

A working iOS Packet Tunnel requires the `packet-tunnel-provider` Network Extension entitlement and the shared App Group entitlement in the provisioning profiles for both the app and extension. A free Personal Team profile generally cannot provision this capability. A third-party signing certificate is not sufficient unless its provisioning profile grants the required entitlements. Therefore an unsigned IPA is not guaranteed to become a working VPN after signing.

Do not commit certificates, private keys, provisioning profiles, or Apple account credentials.

## Next milestones

1. Complete parsing and conversion of every supported share-link format into sing-box JSON.
2. Connect the app UI to `NETunnelProviderManager` and persist profiles securely.
3. Test the Packet Tunnel and Libbox runtime on a physical iPhone.
4. Add subscription refresh, QR import, latency checks, connection statistics and error recovery.
5. Produce a correctly provisioned and signed IPA.

## Licensing

sing-box is GPL-3.0-or-later with an additional naming clause. See [ATTRIBUTIONS.md](ATTRIBUTIONS.md) and the upstream [sing-box repository](https://github.com/SagerNet/sing-box). Review third-party license obligations before distributing builds.
