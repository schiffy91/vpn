# The program against a real kernel and NetworkManager: one guest is a WireGuard server, the other has this
# module and an ordinary user who chooses a file and switches the tunnel.
{ pkgs, inputs }:
(inputs.btrc.lib.vmTest pkgs) {
  name = "vpn-tunnel";
  root = ./..;
  testkit = "tests/testkit";
  scenario = ./Tunnel.btrc;
  extraFiles = [ ./btrc.toml ../src ];
  nodes.server = { lib, pkgs, ... }: {
    networking.interfaces.eth1.ipv4.addresses = lib.mkForce [{ address = "10.55.1.1"; prefixLength = 24; }];
    networking.firewall.allowedUDPPorts = [ 51820 ];
    environment.systemPackages = [ pkgs.wireguard-tools ];
  };
  nodes.client = { lib, ... }: {
    imports = [ (import ../nix/module.nix { inherit inputs; }) ];
    programs.vpn.enable = true;
    networking.networkmanager.enable = true;
    networking.interfaces.eth1.ipv4.addresses = lib.mkForce [{ address = "10.55.1.2"; prefixLength = 24; }];
    security.polkit.enable = true;
    users.users.deck = { isNormalUser = true; extraGroups = [ "networkmanager" ]; };
  };
}
