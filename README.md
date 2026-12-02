# ProstoTrafik

An iPhone VPN client project built around the sing-box core.

## Planned support

- VLESS, VMess, Trojan, Shadowsocks
- Hysteria2, TUIC, WireGuard
- Import individual share links and subscription URLs
- Paste from clipboard and scan QR codes
- Server list, latency checks, connect/disconnect and VPN status

## Project status

This repository currently contains the initial SwiftUI app scaffold and CI build workflow. **It is not yet a functional VPN client and does not produce a signed IPA.** The actual VPN data plane still needs the sing-box iOS Libbox framework and an iOS Packet Tunnel Network Extension target.

## Build

The Xcode project is generated from `project.yml` using XcodeGen:

```sh
brew install xcodegen
xcodegen generate
xcodebuild -project ProstoTrafik.xcodeproj -scheme ProstoTrafik -sdk iphonesimulator -configuration Debug build
```

Open `ProstoTrafik.xcodeproj` in Xcode after generating it.

## iOS signing and VPN requirements

Installing an app with an ordinary Apple ID or a third-party signing service does not guarantee that its VPN extension can run. A working Packet Tunnel extension requires the appropriate Network Extension entitlement in the provisioning profile. Do not put certificates, private keys, provisioning profiles, or Apple account credentials in this repository.

## Next implementation milestones

1. Integrate a compatible sing-box Libbox XCFramework.
2. Add a Packet Tunnel Provider extension and bridge its lifecycle to the app.
3. Complete subscription decoding, protocol parsing and configuration validation.
4. Add latency testing and robust connection state handling.
5. Configure signing and produce a distributable IPA using a suitable Apple signing setup.

## License

Not specified yet.
