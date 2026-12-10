{ config, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    v2rayn
    /* hiddify-app */
  ];
  services.v2raya = {
    enable = true;
    cliPackage = pkgs.xray;
    package = pkgs.v2raya.override {
      v2ray = pkgs.xray;
    };
  };
}
