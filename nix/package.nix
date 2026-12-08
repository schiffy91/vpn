{ pkgs, inputs }:
let
  build = inputs.btrc.lib.buildPackage pkgs;
  src = pkgs.lib.fileset.toSource {
    root = ../src;
    fileset = pkgs.lib.fileset.fileFilter (file: file.hasExt "btrc" || file.name == "btrc.toml" || file.name == "btrc.lock") ../src;
  };
in rec {
  # Unwrapped privileged helper managing only the isolated nftables table `inet btrc_vpn_killswitch`.
  # Built without a shell wrapper so NixOS `security.wrappers` can grant `cap_net_admin+ep` directly.
  killswitch = build {
    name = "vpn-killswitch";
    inherit src;
    programs = {
      vpn-killswitch = "KillSwitchMain.btrc";
    };
    linkPlan = true;
  };

  # The desktop window, CLI, and tray status item. Wrappers pin exact Nix store paths for
  # sibling `vpn`, `nmcli`, `nft`, Vulkan, and the NixOS `vpn-killswitch` security wrapper.
  vpn = build {
    name = "vpn";
    inherit src;
    programs = {
      vpn = "Main.btrc";
      vpn-tray = "TrayMain.btrc";
    };
    linkPlan = true;
    buildInputs = [ pkgs.gtk4 pkgs.wayland pkgs.libx11 ];
    postInstall = ''
      wrapProgram "$out/bin/vpn" \
        --prefix LD_LIBRARY_PATH : "${pkgs.vulkan-loader}/lib" \
        --prefix PATH : "${pkgs.lib.makeBinPath [ pkgs.networkmanager pkgs.nftables ]}" \
        --set VPN_NMCLI_BIN "${pkgs.networkmanager}/bin/nmcli" \
        --set VPN_KILLSWITCH_BIN "/run/wrappers/bin/vpn-killswitch"
      wrapProgram "$out/bin/vpn-tray" \
        --prefix LD_LIBRARY_PATH : "${pkgs.vulkan-loader}/lib" \
        --prefix PATH : "${pkgs.lib.makeBinPath [ pkgs.networkmanager pkgs.nftables ]}" \
        --set VPN_BIN "$out/bin/vpn" \
        --set VPN_NMCLI_BIN "${pkgs.networkmanager}/bin/nmcli" \
        --set VPN_KILLSWITCH_BIN "/run/wrappers/bin/vpn-killswitch"
    '';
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
