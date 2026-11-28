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

With the Python reference compiler of btrc `8525f5920` (main plus the stdlib and codemod fix pass, on macOS aarch64), and btrc's testkit linked at `tests/testkit` as `make testkit` does. The first pass of this migration used btrc `a299d644c`. The fix pass needs no change to these sources, and its improved codemod changes nothing here.

| Entry | macOS target | Linux target |
| --- | --- | --- |
| `src/Main.btrc` | transpiles, no diagnostics | transpiles, no diagnostics (stopped in `Library.Interop.Callback` with `a299d644c`) |
| `tests/UnitTests.btrc` | transpiles, no diagnostics; compiled and run: `PASS: the chosen file is remembered, private, absolute and survives a damaged configuration` | transpiles, no diagnostics |
| `tests/Tunnel.btrc` | transpiles, no diagnostics | transpiles, no diagnostics |
| package `src/` (`--build-package`) | archive builds, no diagnostics | not tried |

The compiler type-checks every stdlib call, so `GUI`, `CallbackScope`, `ChildProcess.run`, `ApplicationDirectories.resolveStandard`, `FileSystem.writeAtomic` and the testkit's `Lab` all still have the shape this code uses.

The Linux column ran with `--target linux-aarch64` against a scratch sysroot: symlinks to the glibc, kernel-header and libX11 store paths this Mac already holds, with cflags-only pkg-config stand-ins. That type-checks and lowers the Linux providers of the stdlib and reads the real native headers. It compiles and links nothing.

The `Library.Interop.Callback` failure the first pass found on the Linux target (a by-value `pthread_mutex_t`, which glibc declares as a union, and `nanosleep` without a feature-test macro) is fixed in btrc's fix pass, so the window now type-checks against the Linux implementation of `Library.UI.Native` too.

## What was not checked

- No C was compiled for Linux, so the Callback fix is checked against glibc's headers only, not built or run there.
- Apart from the unit suite's macOS run above, no C was compiled and no test was run: `unit-vpn` and `vm-tunnel` (KVM) both need the new btrc as the flake input.
- `nix/package.nix` still passes `gtk4`, `wayland` and `libx11` as build inputs. The new `Library.UI.Native` manifest asks pkg-config only for `wgpu-native` on Linux, so some of those may now be unused. They were left alone because that needs a Linux build to confirm.

## Remaining steps

1. Bump the `btrc` flake input to the revision that lands the restructured stdlib with the fix pass (`nix flake update btrc`) and commit `flake.lock`.
2. `make lint` (`nix flake check --no-build`).
3. `make unit` (`ci/checks.sh unit`, the `unit-vpn` check).
4. `make vm` on a Linux machine with KVM (`ci/checks.sh vm`, the `vm-tunnel` check).
5. Open the window once by hand. The README already says the buttons and the file chooser are not covered by a test.

## Merge order

This repository is a flake input of schiffy91/nixos. Merge this branch before the nixos migration bumps its `vpn` input, and after btrc itself lands.
