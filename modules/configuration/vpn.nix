{ config, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    v2rayn
  ];
  services.v2raya.enable = true;
}
