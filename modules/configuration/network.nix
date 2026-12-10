{ inputs, config, pkgs, ... }:

{
  services.strongswan.enable = true;

  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
    networkmanager.plugins = with pkgs; [
      networkmanager_strongswan
    ];

    firewall.enable = true;
  };
}
