# VPN on NixOS: the program, its launcher, and a firewall that lets a tunnel's replies in. The module knows
# nothing of the system it is used in beyond NixOS itself and NetworkManager.
{ inputs }: { config, lib, pkgs, ... }:
let
  cfg = config.programs.vpn;
  programs = import ./package.nix { inherit pkgs inputs; };
in {
  options.programs.vpn = with lib.types; {
    enable = lib.mkEnableOption "VPN, a switch for a WireGuard tunnel";
    icon = lib.mkOption { type = path; readOnly = true; default = programs.icon; description = "The icon as a PNG, for a launcher that takes no SVG."; };
  };
  config = lib.mkIf cfg.enable {
    assertions = [{ assertion = config.networking.networkmanager.enable; message = "programs.vpn brings its tunnel up through NetworkManager."; }];
    environment.systemPackages = [ programs.vpn programs.entry ];
    # A tunnel that carries everything answers from an address the strict reverse-path filter drops.
    networking.firewall.checkReversePath = lib.mkDefault "loose";
  };
}
