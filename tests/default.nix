{ pkgs, inputs }:
let
  tests = (inputs.btrc.lib.buildPackage pkgs) {
    name = "vpn-tests";
    src = (import ./lib/test-source.nix { inherit pkgs inputs; }) {
      root = ./..;
      fileset = pkgs.lib.fileset.unions [
        ./UnitTests.btrc ./btrc.toml (pkgs.lib.fileset.fileFilter (file: file.hasExt "btrc" || file.name == "btrc.toml" || file.name == "btrc.lock") ../src)
      ];
    };
    programs.vpn-unit-tests = "tests/UnitTests.btrc";
  };
in pkgs.runCommand "vpn-check" { } ''
  ${tests}/bin/vpn-unit-tests
  touch $out
''
