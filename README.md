# VPN

A switch for one WireGuard tunnel: a small window that says whether the
tunnel is up, a button that turns it on or off, and a button that picks the
WireGuard file. It is a [BTRC](https://github.com/schiffy91/btrc) program for
NixOS machines that use NetworkManager, made for a Steam Deck: the same window
works in Desktop Mode and, as a Steam shortcut, in Game Mode.

## Using it

Start **VPN** from the launcher, or from its Steam shortcut in Game Mode.

1. **Choose file…** opens the desktop's file chooser. Pick the `.conf` file
   your VPN provider or your own server gave you.
2. **Connect** brings the tunnel up; the button then reads **Disconnect**.

The same from a terminal:

```
vpn status         connected, connecting or disconnected
vpn connect        bring the tunnel up from the chosen file
vpn disconnect     take it down
vpn toggle         the other of the two
vpn choose [FILE]  remember FILE; without FILE, ask with the file chooser
```

## How it works

The program remembers one thing, in `~/.config/vpn/config.json`: where the
file is.

```json
{ "file": "/home/deck/Documents/home.conf" }
```

The file stays where you keep it. To connect, the program hands a copy to
NetworkManager (`nmcli connection import --temporary`), which keeps the
profile, named `vpn`, in memory only. The copy lives in your runtime
directory, readable by you alone, for as long as the import takes. To
disconnect, the profile is deleted. Nothing is written under `/etc`, and after
a reboot nothing is left but your file and the one line above.

A profile of your own that is also named `vpn` would be replaced.

## Configuration

```nix
{
  inputs.vpn.url = "github:schiffy91/vpn";
  # in a NixOS configuration with NetworkManager:
  imports = [ inputs.vpn.nixosModules.default ];
  programs.vpn.enable = true;
}
```

The module installs the program and its launcher, and loosens the firewall's
reverse-path filter to `"loose"` unless the configuration says otherwise: a
tunnel that carries all traffic is answered from an address the strict filter
drops. `config.programs.vpn.icon` is the icon as a PNG, for a Steam shortcut.

The user needs NetworkManager's permission to add and remove connections,
which NixOS gives to the `networkmanager` group.

## Repository

| Path | What it is |
| --- | --- |
| `src/Settings.btrc` | The remembered file. |
| `src/Tunnel.btrc` | The tunnel as a NetworkManager profile. |
| `src/Window.btrc`, `src/Main.btrc` | The window and the commands. |
| `nix/` | The package, its launcher and icon, and the NixOS module. |
| `tests/` | The unit suite and the two-machine scenario. |

`make testkit` links btrc's test kit for an editor; `make lint`, `make unit`
and `make vm` run what `ci/local.json` names.

## What is verified

- `unit-vpn`: the chosen file is remembered, kept private and absolute, and
  a damaged configuration counts as no choice.
- `vm-tunnel` (needs KVM): against a real WireGuard server in a second guest,
  an ordinary user chooses a file whose name has a space in it, connects,
  reaches the server through the tunnel, toggles it down and up, and
  disconnects; the key is found nowhere but the user's file; a file that is
  no WireGuard file is refused and leaves nothing behind.

Not verified by a test: the window's buttons and the file chooser. The window
was looked at once in a headless compositor.
