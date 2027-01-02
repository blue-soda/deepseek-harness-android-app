# DeepSeek Harness Remote

Continue DeepSeek Harness sessions and experimental Codex workspaces from another device over an end-to-end encrypted connection.

[GitHub](https://github.com/blue-soda/ds-harness-remote) · [Full guide](https://github.com/blue-soda/ds-harness-remote#readme) · [中文说明](https://github.com/blue-soda/ds-harness-remote/blob/main/README.zh.md) · [Releases](https://github.com/blue-soda/ds-harness-remote/releases) · [Browser workspace](https://github.com/blue-soda/ds-harness-remote#browser-workspace-pwa)

`ds-harness-remote` is the Remote Host and workspace plugin for DeepSeek Harness. Harness keeps running on your work computer with its existing workspaces, tools, and permission controls; Remote gives authorized devices another window into that environment.

> Install this package with `dsh plugin`, not `npm install`. The DSH command updates the selected profile and adds the required bundle configuration.

> **This is a fork** of [liguobao/ds-harness-remote](https://github.com/liguobao/ds-harness-remote) (MIT),
> published as [`@blue-soda/dsh-remote`](https://www.npmjs.com/package/@blue-soda/dsh-remote).
> The original project and its contributors are credited in [LICENSE](LICENSE) and `contributors`.

## Install

### DSH Desktop

Check the plugin manager for an existing Remote installation before adding this package.

### Existing DSH installation

Add the current package version to the `web` profile, then restart Harness:

```sh
dsh plugin --profile web add -w @blue-soda/dsh-remote@0.6.6
```

### dsh-TUI Host

Remote can also run as a Host in a terminal-only [dsh-TUI](https://github.com/ccch1mneyyy/dsh-TUI) profile:

```sh
dsh plugin --profile dsh-tui add -w @blue-soda/dsh-remote@0.6.6
```

After starting dsh-TUI, manage Remote with `/remote`, `/remote login`, `/remote status`, and `/remote logout`.

## Highlights

- Continue active Harness sessions and review progress from another computer, VS Code, or the installable account-level browser workspace (PWA).
- Send text and image prompts, answer questions, and handle permission requests.
- Open workspaces on another authorized computer without replacing the native Harness interface.
- Use the official workspace file tree and bounded read-only previews on supported Harness versions.
- Use the DeepSeek Harness 0.2.2 background-job panel over Remote: `job/list` and `job/follow` streams plus `job/kill` are forwarded to the Host.
- Use an optional Host-local terminal and authorized loopback development-service previews.
- Open Host Codex projects in the existing Remote UI through the optional experimental Codex domain. It is **off by default** since 0.5.1: turn it on in the DeepSeek Remote settings card, which starts `codex app-server` on the Host and applies immediately.
- Open a Host Workspace even after its directory was deleted: its registered Sessions remain reachable over Remote, matching what the Host itself can open.
- Expired Remote credentials are treated as unauthorized, so a long-offline device re-authorizes through the logged-in DSH session instead of staying on "正在登录…".
- Native file reads check the resolved Session workspace and reject paths outside it, including symlink escapes. The legacy `readAll` endpoint is capped at 4 MiB.
- The Remote dialog renders through a body portal, so it is no longer squeezed into a transformed mobile sidebar. The Host controls share one line box, the Codex entry reads **Codex设置 / Codex Settings**, and the sidebar **退出** link disappears after a final fallback to local.
- Long Codex histories load tail-first: the Host indexes turn ids without full items, loads full items from the newest turns, and the client reuses its last page for 60 seconds. A real 136-turn thread opens from its 25 newest turns (a 50-message page) instead of reading the whole thread.
- Reach the Host without opening a public listening port or configuring router port forwarding.

## Compatibility

Remote `0.6.6` targets DeepSeek Harness `0.4.0-rc.2` and keeps `dsh-v0.3.0-rc.5` support. Both peers should use compatible Harness versions. The plugin keeps the V3 Remote capability for modern Typert hosts, including 0.3.0-rc.5, and retains adapters for older Typert and ApiProxy hosts. See the [compatibility guide](https://github.com/blue-soda/ds-harness-remote/blob/main/docs/compatibility.md) for details.

## Codex history diagnostics

The Codex virtual harness runs in the DSH client's Node process. By default it writes **no** cache diagnostics file. To enable the optional metadata file, start the **client** with:

```sh
DSH_CODEX_HISTORY_STATS=1
```

It then writes `codex-history-cache-stats.json` under `$DSH_HOME` (default `~/.dsh`) on cache hits/misses. The file contains only cache metadata - `hits`/`misses`, TTL, session id, record count, cursor, first/last seq and age - never message text, tool output or event data. The switch is checked in the client Node process; it has no effect on the Host's history pages.

## Self-hosted Server

This repository includes a self-hosted Server in [`apps/server`](https://github.com/blue-soda/ds-harness-remote/tree/main/apps/server) that supports multiple accounts, with devices and tokens namespaced per account. `DSH_SERVER_ACCOUNT` and `DSH_SERVER_PASSWORD` configure a seed account; the Server has no human web login, and a Host authorizes with the DeepSeek account DSH is already using (`DSH_SERVER_DEEPSEEK_LOGIN=on`). It provides device credentials, encrypted Control/Noise forwarding, WebRTC signaling, per-link ICE/TURN configuration, Relay, a device-status page, and the account-level browser workspace at `/app/remote/` with an installable PWA manifest. WebRTC is enabled by default since 0.6.6; set `DSH_SERVER_WEBRTC=off` for relay-only operation.

A Host that is already authorized to an account keeps a long-lived browser workspace link and QR code behind a compact Remote panel button. The Host generates a 256-bit key locally and registers only its SHA-256 digest with the Server. Opening the link creates a 30-day browser session; the browser then lists the account's Hosts and loads the selected Host's own DSH Web frontend over the Server-to-Host link, preferring WebRTC LAN/P2P/TURN and falling back to Relay. The browser workspace shows the active mode at the top; the browser itself still connects to the Server over HTTPS/WSS. The DeepSeek token never enters the browser. Regenerating the link in the plugin rotates the key and revokes every browser session opened from the old link; deleting the Host in `/app/remote/` disconnects it and revokes its sessions. The trust boundary is documented in [Browser workspace](https://github.com/blue-soda/ds-harness-remote/blob/main/docs/browser-workspace.md). The Server does not include the upstream custom Remote Web site or Admin.

## Security boundary

- Session traffic is encrypted on the Client and decrypted only by the selected Host using `Noise_IK_25519_ChaChaPoly_SHA256`.
- Account membership and the Host's locally pinned device identity must both authorize a connection.
- The Host creates outbound connections only; it does not listen on a public port.
- Browser sessions are obtained from a Host-issued long-lived link whose key stays local; the Server stores only its SHA-256 digest. The DeepSeek token stays on the Host, and the Server is the trusted endpoint for the browser leg.
- Remote does not expose general tool RPC, remote desktop, or file-mutation APIs.
- Native workspace-file reads are path-confined before dispatch: absolute paths outside the workspace, `..`, symlinked ancestors/targets and oversized `readAll` requests are refused.
- Interactive terminals are enabled by default and can be disabled in the Host-local Remote settings; they run as the Host user independently of Agent approvals.

## Documentation

- [Complete guide](https://github.com/blue-soda/ds-harness-remote#readme)
- [dsh-TUI Remote guide](https://github.com/blue-soda/ds-harness-remote/blob/main/docs/dsh-tui.md)
- [Codex Remote technical notes](https://github.com/blue-soda/ds-harness-remote/blob/main/docs/codex-remote.md)
- [End-to-end encryption](https://github.com/blue-soda/ds-harness-remote/blob/main/docs/end-to-end-encryption.md)
- [Network and transport](https://github.com/blue-soda/ds-harness-remote/blob/main/docs/network.md)
- [Protocol reference](https://github.com/blue-soda/ds-harness-remote/blob/main/docs/protocol.md)
- [Changelog](https://github.com/blue-soda/ds-harness-remote/blob/main/CHANGELOG.md)

This is an independent community project and is not an official DeepSeek product. Licensed under the [MIT License](./LICENSE).
