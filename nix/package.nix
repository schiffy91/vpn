{ pkgs, inputs }:
let
  build = inputs.btrc.lib.buildPackage pkgs;
  src = pkgs.lib.fileset.toSource {
    root = ../src;
    fileset = pkgs.lib.fileset.fileFilter (file: file.hasExt "btrc" || file.name == "btrc.toml" || file.name == "btrc.lock") ../src;
  };
in rec {
  # The program: the window when it is given no command. It asks NetworkManager for the tunnel through nmcli
  # and the desktop for a file through zenity.
  vpn = build {
    name = "vpn";
    inherit src;
    programs.vpn = "Main.btrc";
    linkPlan = true;
    buildInputs = [ pkgs.gtk4 pkgs.wayland pkgs.libx11 inputs.btrc.packages.${pkgs.stdenv.hostPlatform.system}.wgpu-native ];
    wrapperArgs = [
      "--prefix" "LD_LIBRARY_PATH" ":" "${pkgs.vulkan-loader}/lib"
      "--prefix" "PATH" ":" (pkgs.lib.makeBinPath [ pkgs.networkmanager pkgs.zenity ])
    ];
  };
  # The icon as Steam and other launchers that take no SVG want it.
  icon = pkgs.runCommand "vpn-icon.png" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    rsvg-convert --width 256 --height 256 ${../assets/icon.svg} --output $out
  '';
  # Named after the program, so the desktop gives the window this name and icon.
  entry = pkgs.makeDesktopItem {
    name = "vpn";
    desktopName = "VPN";
    comment = "Connect to a WireGuard VPN";
    exec = "${vpn}/bin/vpn";
    icon = "${../assets/icon.svg}";
    categories = [ "Network" ];
  };
}
