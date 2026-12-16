# ProstoTrafik

An iPhone app for managing VPN server links and handing selected profiles to the third-party INCY VPN client.

## Supported link formats

- VLESS, VMess, Trojan, Shadowsocks
- Hysteria2, TUIC, WireGuard
- HTTP(S) subscription URLs

## Current features

- Import individual server links and HTTP(S) subscriptions
- Parse supported server links and show imported servers
- Select a server
- Measure TCP connection latency to server endpoints
- Send the selected server or subscription to INCY using its documented deep-link interface
- Request VPN connection in INCY using `incy://connect`
- Manage and delete subscriptions

## INCY integration

ProstoTrafik does not create or own a VPN tunnel. The VPN tunnel is provided and controlled by the separately installed INCY app.

The integration uses INCY's documented deep links:

- `incy://import/{data}` to import a server link or subscription
- `incy://connect` to request connection
- `incy://disconnect` and `incy://toggle` are documented by INCY but are not currently exposed in the ProstoTrafik UI

Typical flow:

1. Select a server in ProstoTrafik.
2. Tap the large handoff button. INCY opens and asks to import the selected link.
3. Confirm the import in INCY.
4. Select the imported server/profile inside INCY.
5. Return to ProstoTrafik and tap **Connect through INCY**. This sends INCY's documented connect command.

Important: the connect command operates on the profile currently selected in INCY. ProstoTrafik cannot read INCY's internal selection or reliably verify tunnel status through this deep-link interface. The user must confirm the right profile is selected in INCY.

Install INCY separately. If it is not installed, the handoff and connect commands cannot open.

## Attribution

INCY is a separate third-party VPN client. ProstoTrafik's integration is based on the public deep-link documentation published by the INCY project: https://docs.incy.cc/deep-links/

ProstoTrafik is not presented as an official INCY product or partnership.

## iOS VPN permissions

The VPN capability and Network Extension belong to INCY, not ProstoTrafik. INCY still needs its own valid iOS VPN configuration and the user's system approval. This integration does not bypass Apple's signing or entitlement requirements for the VPN app.

## Build in GitHub Actions

Push to `main` or run the iOS build workflow manually. The workflow generates the Xcode project, builds the app without signing, packages an unsigned IPA, and uploads it as the `ProstoTrafik-unsigned-IPA` artifact.

Open [GitHub Actions](https://github.com/eldar2013/ProstoTrafik/actions) and download the artifact from a successful run.
