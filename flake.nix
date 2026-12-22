{
  inputs = {
    # nixpkgs.url = "github:nixos/nixpkgs/release-25.05";  # stable
    nixpkgs.url = "github:nixos/nixpkgs";  # rolling release

    # For managing /home directory
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # For customizing KDE Plasma
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Custom KDE Plasma pager widget
    pager = {
      url = "https://github.com/SourTyJohn/kde-pager/archive/refs/tags/release.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NixOS profiles to optimize settings for different hardware
    hardware.url = "github:nixos/nixos-hardware";

    # Global catppuccin theme
    catppuccin.url = "github:catppuccin/nix";

    # Nix User Repository
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Disko
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Azgaar's Fantasy Map Generator
    fantasy-map-generator = {
      url = "github:Azgaar/Fantasy-Map-Generator";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # OpenClaw gateway (packaged runtime + systemd module)
    nix-openclaw = {
      url = "github:openclaw/nix-openclaw";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
      self,
      catppuccin,
      home-manager,
      nixpkgs,
      nur,
      disko,
      ...
    }@inputs:
    let
      #  /-------------------------/ Settings \----------------------------\
      userConfig = {
        users = {
          nix = {  # username in system
            isNormalUser = true;
            description = "Admin";  # displayed username on lock screen
            extraGroups = [ "networkmanager" "wheel" "docker" "postgres" ];
            initialPassword = "changethis";
          };
        };

        home-manager-username = "nix";
        home-manager-home-dir = "/home/nix";
      };
      #  \-------------------------\ --------- /----------------------------/

      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
    in
    {
    
    devShells.${system} = {
      backend = pkgs.mkShell {
        # Tools available in the shell
        buildInputs = with pkgs; [
          bash

          openblas

          python312
          python312Packages.pip
          python312Packages.wheel
          python312Packages.setuptools

          poetry
          pkg-config
          libmysqlclient
          libGL
          stdenv.cc.cc.lib

          python312Packages.greenlet
        ];

        # Commands to run when the shell starts
        shellHook = ''
          echo "Python development shell:"
          python3 --version
          echo ""
          pip3 list
        '';
      };

      golang = pkgs.mkShell {
        buildInputs = with pkgs; [
          go
          golangci-lint
          gotools
          go-junit-report
          go-task
          goreleaser
          sqlc
          docker-compose
        ];
        shellHook = ''
          echo "Golang development shell:"
          go version
        '';
      };

      default = pkgs.mkShell {
        inputsFrom = [
          self.devShells.${system}.backend
        ];
      };
    };

    nixosConfigurations = {
      default = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; inherit userConfig; };
        modules = [
          disko.nixosModules.disko
          ./hosts/default/configuration.nix
          inputs.home-manager.nixosModules.default
          inputs.nix-openclaw.nixosModules.openclaw-gateway
        ];
      };

      # Ryzen 7 255 (Radeon 780M) + RTX 5050 laptop
      amd = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; inherit userConfig; };
        modules = [
          disko.nixosModules.disko
          ./hosts/amd/configuration.nix
          inputs.home-manager.nixosModules.default
          inputs.nix-openclaw.nixosModules.openclaw-gateway
        ];
      };
    };

    homeConfigurations = {
      default = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit inputs; inherit userConfig; };
        modules = [
          ./hosts/default/home.nix
          catppuccin.homeModules.catppuccin  # System theme for plasma6
          nur.modules.homeManager.default  # Nix User Repos
        ];
      };

      amd = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit inputs; inherit userConfig; };
        modules = [
          ./hosts/default/home.nix
          catppuccin.homeModules.catppuccin  # System theme for plasma6
          nur.modules.homeManager.default  # Nix User Repos
        ];
      };
    };
  };
}
