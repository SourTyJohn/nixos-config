{ config, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    v2rayn
    /* hiddify-app */
  ];
  services.v2raya = {
    enable = true;
    cliPackage = pkgs.xray;
  };
}
