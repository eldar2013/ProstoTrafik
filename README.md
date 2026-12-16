# ProstoTrafik

An iPhone app for managing VPN subscriptions and handing selected server links to an installed VPN client.

## Supported link formats

- VLESS, VMess, Trojan, Shadowsocks
- Hysteria2, TUIC, WireGuard
- HTTP(S) subscription URLs

## Current features

- Import individual server links and HTTP(S) subscriptions
- Parse supported server links and show imported servers
- Select a server
- Measure TCP connection latency to server endpoints
- Share the selected server link through the iOS share sheet so a compatible installed VPN client can import it
- Manage and delete subscriptions

## External VPN client mode

ProstoTrafik does **not** create a VPN tunnel or route device traffic itself. When you tap the large share button, iOS opens the standard share sheet with the selected server link. Choose an installed VPN app that supports importing that link format.

Whether an app appears in the share sheet, and whether it accepts a given link, depends on that app's iOS share/import support. ProstoTrafik cannot force another app to import or connect. If the target app does not appear, copy the link from the server details and paste it into that app manually.

This mode does not require ProstoTrafik to have the Network Extension entitlement. The external VPN app still needs its own valid iOS VPN capability and configuration.

## Build in GitHub Actions

Push to `main` or run the iOS build workflow manually. The workflow generates the Xcode project, builds the app without signing, packages an unsigned IPA, and uploads it as the `ProstoTrafik-unsigned-IPA` artifact.

Open [GitHub Actions](https://github.com/eldar2013/ProstoTrafik/actions) and download the artifact from a successful run.

## Licensing

The app no longer embeds sing-box in external-client mode. Review the licenses of any third-party components added to the project before distribution.
