{
  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix.url = "github:ryantm/agenix";
    oom-hardware.url = "github:robertjakub/oom-hardware";
    #oom-unstable.url = "nixpkgs/<rev>";
    #nixpkgs-testing.url = "path:/home/bestest/projects/nixpkgs";
    # nixos-raspberrypi = {
    #   #url = "github:nvmd/nixos-raspberrypi/v1.20260317.0";
    #   url = "github:nvmd/nixos-raspberrypi/main";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
    nixos-uconsole = {
      url = "github:nixos-uconsole/nixos-uconsole";
      #inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = {self, nixpkgs, nixpkgs-unstable, home-manager, nixos-hardware, agenix, oom-hardware, nixos-uconsole, ...}@attrs:
  let
    system = "x86_64-linux";
    hostPlatform = "x86_64-linux";
    # adds pkgs.unstable
    overlay-unstable-sub = final: prev: {
      unstable = import nixpkgs-unstable {
        system = prev.system;
        config.allowUnfree = true;
      };
      stable = import nixpkgs {
        system = prev.system;
        config.allowUnfree = true;
      };
    };
    common-modules = [
      { nixpkgs.overlays = [overlay-unstable-sub]; }
      agenix.nixosModules.default
      { environment.systemPackages = [ agenix.packages.${system}.default ]; }
    ];
    # provides an easy way to import home-manager configs
    home-manager-config = toplevel: [
      home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.users.bestest = toplevel;
        home-manager.backupFileExtension = "backup";
      }
    ];
    #ienCrossPkgs = (import nixpkgs-unstable {system = "x86_64-linux";}).pkgsCross.aarch64-multiplatform;
    # I think same thing but more explicit
    ienCrossPkgs = import nixpkgs-unstable {
      localSystem = "x86_64-linux";
      crossSystem = "aarch64-linux";
    };
    rpi4-allow-missing-overlay = final: prev: {
      makeModulesClosure = x:
        prev.makeModulesClosure (x // {allowMissing = true;});
    };
  in rec {
    nixosConfigurations = {
      # framework 16 system
      # this (and the nixpkgs module below) allow for just this system to run entirely on unstable nixpkgs
      # which is needed for hyprland latest to work because mesa
      hoid = nixpkgs-unstable.lib.nixosSystem {
        inherit system;
        specialArgs = attrs;
        modules = [
          {nixpkgs.config.pkgs = import nixpkgs-unstable {inherit system; config.allowUnfree = true;};}
          ./nixos/hosts/hoid/configuration.nix
          nixos-hardware.nixosModules.framework-16-7040-amd
        ] ++ common-modules ++ home-manager-config (import ./nixos/hosts/hoid/home.nix);
      };
      # home server
      urithiru = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = attrs;
        modules = [
          ./nixos/hosts/urithiru/configuration.nix
        ] ++ common-modules ++ home-manager-config (import ./nixos/hosts/urithiru/home.nix);
      };
      # uConsole (rpi cm4)
      ienOld = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = attrs;
        modules = [
          #{ nixpkgs.overlays = [rpi4-allow-missing-overlay]; }
          "${nixpkgs}/nixos/modules/profiles/base.nix"
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image.nix"
          # nixos-raspberrypi.nixosModules.raspberry-pi-4.base
          # nixos-raspberrypi.nixosModules.raspberry-pi-4.bluetooth
          ./nixos/hosts/ien2/configuration.nix
          ./nixos/hosts/ien2/sd-image.nix
        ] ++ common-modules ++ home-manager-config (import ./nixos/hosts/ien/home.nix);
      };
      ien = nixos-uconsole.lib.mkUConsoleSystem {
        system= "aarch64-linux";
        variant = "cm4";
        modules = [
          ./nixos/hosts/ien2/smallconfig.nix
        ] ++ common-modules ++ home-manager-config (import ./nixos/hosts/ien/home.nix);
      };
      # needs to be built with --impure
      ienCross = ienCrossPkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = attrs;
        modules = [
          ./nixos/hosts/ien/configuration.nix
          nixos-hardware.nixosModules.raspberry-pi-4
          { nixpkgs.overlays = [rpi4-allow-missing-overlay]; }
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image.nix"
          ./nixos/hosts/ien/sd-image.nix
        ] ++ common-modules;# ++ nixosConfigurations.ien.modules;
      };
    };
  ien-sd-image = nixosConfigurations.ien.config.system.build.sdImage;
  ien-make = (nixos-uconsole.lib.mkUConsoleImage { variant  = "cm4"; modules = [ ./nixos/hosts/ien2/smallconfig.nix ] ++ common-modules;}).config.system.build.sdImage;
  };
}
