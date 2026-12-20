{ inputs, pkgs, ... }:

{
  imports = [
    ../base_configuration.nix

    # |-----------------------------------------------------------------------------|
    # |                              <  HARDWARE  >                                 |
    # |-----------------------------------------------------------------------------|
    ./disk-cfg.nix
    ./hardware-configuration.nix

    inputs.hardware.nixosModules.common-cpu-intel
    inputs.hardware.nixosModules.common-gpu-nvidia
    inputs.hardware.nixosModules.common-pc-ssd
    inputs.hardware.nixosModules.common-pc-laptop
    ../../modules/configuration/hardware.nix
  ];

  # Pascal (GTX 1050 Ti, sm_61) was dropped from CUDA 13 and the default
  # ollama-cuda build only targets sm_75+, so build against CUDA 12.9 with
  # Pascal enabled.
  services.ollama.package = pkgs.ollama-cuda.override {
    cudaPackages = pkgs.cudaPackages_12_9;
    cudaArches = [ "sm_61" ];
  };
}
