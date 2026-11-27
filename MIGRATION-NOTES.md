# Migrate to btrc's restructured standard library (Wave 10)

## What changed

All six `.btrc` sources went through btrc's migration codemod (`python3 -m src.devex.migrate`), then two were finished by hand.

Imports the codemod rewrote:

| Before | After |
| --- | --- |
| `Library.GUI`, `Library.App` | `Library.UI.Native` |
| `Library.GUI.IButton`, `ILabel`, `IWindow` | `Library.UI.Native.IButton`, `ILabel`, `IWindow` |
| `Library.Callback` | `Library.Interop.Callback` |
| `Library.Console` | `Library.System.Terminal.Console` |
| `Library.Process` | `Library.System.Process` |
| `Library.FileSystem` | `Library.System.FileSystem` |
| `Library.FileSystem.ApplicationDirectories` | `Library.System.FileSystem.ApplicationDirectories` |
| `Library.IO` | `Library.System.FileSystem.IO` |
| `Library.Platform` | `Library.System.Platform` |
| `Library.CLI` | `Library.System.CLI` |
| `Library.Vector`, `Library.JSON` | removed, the Core prelude imports them |

By hand:

- `src/Settings.btrc`: `JSONValue.readFile(path)` no longer exists. The codemod wrote `JSONValue.parse(Path.readAll(path))`; this branch uses the stdlib's own `Path.readJSON(path)`, which is the same call.
- `tests/Tunnel.btrc`: the `CLIArgs(argc, argv)` constructor is now private. `main` takes `Vector<string> args` and reads the lab descriptor through `CLIArgs.from(args)`.

The three manifests and the Nix files are unchanged.

## What was checked

With the Python reference compiler of the new btrc tree (btrc `a299d644c`, on macOS aarch64), and btrc's testkit linked at `tests/testkit` as `make testkit` does:

| Entry | Result |
| --- | --- |
| `src/Main.btrc` | transpiles, no diagnostics (macOS target) |
| `tests/UnitTests.btrc` | transpiles, no diagnostics; compiled and run on macOS: `PASS: the chosen file is remembered, private, absolute and survives a damaged configuration` |
| `tests/Tunnel.btrc` | transpiles, no diagnostics |
| package `src/` (`--build-package`) | archive builds, no diagnostics |

The compiler type-checks every stdlib call, so `GUI`, `CallbackScope`, `ChildProcess.run`, `ApplicationDirectories.resolveStandard`, `FileSystem.writeAtomic` and the testkit's `Lab` all still have the shape this code uses.

## What was not checked

- This program only ships for Linux. On macOS the compiler cannot read Linux native headers (`--target linux-x86_64` needs a Linux sysroot), so `src/Main.btrc` was checked against the macOS implementation of `Library.UI.Native`. The public window, button, label and callback interfaces are shared by both, but the Linux providers themselves were not compiled.
- Apart from the unit suite's macOS run above, no C was compiled and no test was run: `unit-vpn` and `vm-tunnel` (KVM) both need the new btrc as the flake input.
- `nix/package.nix` still passes `gtk4`, `wayland` and `libx11` as build inputs. The new `Library.UI.Native` manifest asks pkg-config only for `wgpu-native` on Linux, so some of those may now be unused. They were left alone because that needs a Linux build to confirm.

## Remaining steps

1. Bump the `btrc` flake input to the revision that lands the restructured stdlib (`nix flake update btrc`) and commit `flake.lock`.
2. `make lint` (`nix flake check --no-build`).
3. `make unit` (`ci/checks.sh unit`, the `unit-vpn` check).
4. `make vm` on a Linux machine with KVM (`ci/checks.sh vm`, the `vm-tunnel` check).
5. Open the window once by hand. The README already says the buttons and the file chooser are not covered by a test.

## Merge order

This repository is a flake input of schiffy91/nixos. Merge this branch before the nixos migration bumps its `vpn` input, and after btrc itself lands.
