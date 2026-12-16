{ inputs, pkgs, ... }:
{
  home.packages = [
    inputs.fantasy-map-generator.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}