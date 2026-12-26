{nixpkgs, pkgs, lib, ...}:
let
  inherit (import ./lib.nix {inherit nixpkgs;}) callPackagesCrossAarch64;
in
{
  imports = [
    ../../../configuration.nix
  ];

  networking.hostName = "ien";

  programs.labwc.enable = true;

  services.greetd = {
    enable = true;
    settings = rec {
      initial_session = {
        command = "labwc";
        user = "bestest";
      };
      default_session = initial_session;
    };
  };

  environment.systemPackages = with pkgs; [
    wezterm
    #firefox
    #libqalculate
    #qalculate-gtk
    fuzzel
    wlr-randr
  ];

  # attempting to add cross compiled kernel
  # nixpkgs.overlays = [ (final: prev: {
  #   boot.kernelPackages.kernel = callPackagesCrossAarch64 prev.boot.kernelPackages.kernel;
  #   })
  # ];
}
