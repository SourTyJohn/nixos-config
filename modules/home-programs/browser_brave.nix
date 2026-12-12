{ config, pkgs, ... }:

{
  programs.brave = {
    enable = true;
    package = pkgs.brave;

    # Optional: force-install extensions by ID
    extensions = [
      "dgdbdodafgaeifgajaajohkjjgobcgje"  # geo spoof
      # "cjpalhdlnbpafiamejdnhcphjbkeiagm" # uBlock Origin
    ];
  };
}