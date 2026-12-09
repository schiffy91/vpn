# VPN

Minimal native WireGuard desktop client and CLI written in [BTRC](https://github.com/schiffy91/btrc) with live-verified OS firewall Kill Switch enforcement and 0.00% idle CPU usage.

## What ships

- Native dark-studio desktop window (`vpn`) and system tray companion (`vpn-tray`) measured at 0.00% idle CPU, with anchored Server Picker and Settings popovers, recent profiles, and Steam Deck Desktop and Game Mode support.
- OS firewall Kill Switch enforcing dedicated `nftables` table `inet btrc_vpn_killswitch` through a scoped NixOS `cap_net_admin+ep` `vpn-killswitch` wrapper on Linux, and `pf` anchor `com.btrc.vpn.killswitch` via `/sbin/pfctl` on macOS.
- The UI and CLI never show `"ON"` or `"armed"` unless live OS firewall rule verification confirms active egress blocking.
- Transient WireGuard staging files live strictly inside verified `0o700` owner-only runtime directories with `0o600` permissions (never in `/tmp`), are zeroed in place before unlinking, and leave nothing under `/etc` after disconnect.
- NetworkManager (`nmcli connection import --temporary`, profile `vpn`) with `wg-quick` fallback on Linux; `scutil` or `wg-quick` with `wireguard-go` on macOS.

## Quick start

Launch VPN from the desktop launcher, its Steam shortcut, or the terminal:

```sh
vpn                              # open the window
vpn choose [FILE]                # remember a .conf file (or open native file picker)
vpn connect                      # bring the tunnel up from the chosen file
vpn disconnect                   # tear the tunnel down and wipe staged copies
vpn toggle                       # connect or disconnect
vpn status                       # print connected, connecting, or disconnected
vpn killswitch [status|on|off]   # inspect or toggle OS firewall Kill Switch
```

`~/.config/vpn/config.json` stores your chosen `.conf` path, recent profiles, and Kill Switch preference. Your WireGuard `.conf` stays wherever you keep it. On Linux with NetworkManager, a pre-existing profile named `vpn` is replaced on connect.

## NixOS configuration

```nix
{
  inputs.vpn.url = "github:schiffy91/vpn";
  # in a NixOS configuration with NetworkManager enabled:
  imports = [ inputs.vpn.nixosModules.default ];
  programs.vpn.enable = true;
}
```

The module installs `vpn`, `vpn-tray`, the desktop launcher, `nftables`, and the scoped `/run/wrappers/bin/vpn-killswitch` security wrapper (`cap_net_admin+ep`, executable by members of `networkmanager`). It defaults `networking.firewall.checkReversePath` to `"loose"` so full-tunnel replies are not dropped, and exposes `config.programs.vpn.icon` (PNG) for Steam shortcuts.

## Layout

| Path | What it holds |
| --- | --- |
| `src/Tunnel.btrc`, `src/Profile.btrc` | WireGuard backends (`nmcli`, `wg-quick`, `scutil`), `0o700`/`0o600` zero-on-unlink staging, and `.conf` parser |
| `src/KillSwitch.btrc`, `src/KillSwitchMain.btrc` | `nftables` / `pf` rule generator, live verifier, and privileged `vpn-killswitch` helper |
| `src/Window.btrc`, `src/TrayMain.btrc`, `src/Main.btrc` | Desktop window, system tray companion, and CLI entry point |
| `nix/` | Packages (`vpn`, `vpn-tray`, `vpn-killswitch`), launcher, icon, and NixOS module |
| `tests/` | Unit tests (`UnitTests.btrc`), declarative UI QA (`VpnQA.btrc`), and KVM two-machine tunnel test |

## Verification

| Command | What it runs |
| --- | --- |
| `make unit` / `make unit-local` | `tests/UnitTests.btrc`: settings persistence, `0o700`/`0o600` zero-on-unlink key hygiene, and `nftables`/`pf` rule generation and verifier contracts |
| `make qa` | `build/vpn-qa` (`tests/VpnQA.btrc`): declarative QASuite covering all 9 UI states, 23 edges, 6 invariants (including kill-switch honesty), 5x commuter switch journey, 200-step monkey, 60-step live resize, and 1.5 s idle CPU check; tested under ASan and UBSan |
| `make vm` | `vm-tunnel` (needs KVM): two-machine WireGuard test verifying tunnel traffic, toggle, disconnect, invalid file rejection, and zero leaked key copies |
| `make lint` | `nix flake check --no-build` |

`make testkit` links BTRC's test kit at `tests/testkit` for local development.

## Platforms and status

VPN supports Linux and macOS. `flake.nix` packages `x86_64-linux` and `aarch64-linux` (including the NixOS module and KVM tunnel suite). On macOS, build locally with `btrc` (`make unit-local`, `make qa`) and install `wireguard-tools` (for `wg-quick` and `wireguard-go`) or configure a `scutil` NetworkExtension service; arming the macOS `pf` anchor requires `/sbin/pfctl` privileges.
