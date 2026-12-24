{ inputs, ... }:

{
  imports = [
    ../base_configuration.nix

    # |-----------------------------------------------------------------------------|
    # |                              <  HARDWARE  >                                 |
    # |-----------------------------------------------------------------------------|
    ./hardware-configuration.nix

    inputs.hardware.nixosModules.common-cpu-amd
    inputs.hardware.nixosModules.common-cpu-amd-pstate
    inputs.hardware.nixosModules.common-gpu-nvidia
    inputs.hardware.nixosModules.common-pc-ssd
    inputs.hardware.nixosModules.common-pc-laptop
    ../../modules/configuration/hardware-amd.nix

    swapDevices = [
      {
        device = "/var/lib/swapfile";
        size = 16 * 1024;
      }
    ]
  ];

  # RTX 5050 (Blackwell, sm_120) is covered by the default ollama-cuda build.
}
