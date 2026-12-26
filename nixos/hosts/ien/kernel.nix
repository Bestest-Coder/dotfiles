{nixpkgs, pkgs, nixos-hardware, ...}: let

  inherit (import ./lib.nix {inherit nixpkgs;}) callPackagesCrossAarch64;

  kernelPackagesCfg = {
    linuxPackagesFor,
    nixos-hardware,
    linux_rpi4,
    fetchFromGitHub,
    callPackage
  }: let
    modDirVersion = "6.6.51"; # might be able to choose different, but will figure out later
    tag = "stable_20241008";
  in
    #linuxPackagesFor (linux_rpi4.override {
    linuxPackagesFor ((callPackage "${nixos-hardware}/raspberry-pi/common/kernel.nix" { rpiVersion = 4;}).override {
      argsOverride = {
        version = "${modDirVersion}-${tag}-uc-cm4-bestest";
        inherit modDirVersion;

        src = fetchFromGitHub {
          owner = "raspberrypi";
          repo = "linux";
          rev = tag;
          hash = "sha256-phCxkuO+jUGZkfzSrBq6yErQeO2Td+inIGHxctXbD5U=";
        };
        ignoreConfigErrors = true;
        #hardeningDisable = [ "format" ];
      };
    });
    patches = [
      ./patches/001-OCP8178-backlight-driver.patch
      ./patches/002-drm-panel-add-clockwork-cwu50.patch
      ./patches/003-axp20x-power.patch
      #./patches/004-vc4_dsi-update.patch
      #./patches/006-vc4_dsi-update-20241008.patch
      ./patches/005-bcm2835-audio-staging.patch
      ./patches/007-drm-panel-cwu50-expose-dsi-error-status-to-userspace.patch
      ./patches/008-driver-staging-add-uconsole-simple-amplifier-switch.patch
      ./patches/011-attributes-fix.patch
      ./patches/020-libbpf-const-fix.patch
    ];
in {
  boot.kernelPackages = callPackagesCrossAarch64 kernelPackagesCfg {nixos-hardware = nixos-hardware;};

  # above does not provide for some reason?
  #system.boot.loader.kernelFile = "linux-rpi-aarch64-unknown-linux-gnu-6.6.51-stable_20241008-uc-cm4-bestest";

  boot.initrd.kernelModules = [
    "ocp8178_bl"
    "panel_clockwork_cwu50"
    "vc4"
    "simple-amplifier-switch"
  ];

  boot.kernelPatches =
    (
      map (patch: {
        name = patch + "";
        patch = patch;
      })
      patches
    )
    ++ [
      {
        name = "uconsole-config";
        patch = null;
        #extraStructuredConfig = {
        structuredExtraConfig = with pkgs.lib.kernel; {
          BACKLIGHT_CLASS_DEVICE = yes;
          DRM_PANEL_CLOCKWORK_CWU50 = module;
          SIMPLE_AMPLIFIER_SWITCH = module;
          BACKLIGHT_OCP8178 = module;

          REGMAP_I2C = yes;
          INPUT_AXP20X_PEK = yes;
          CHARGER_AXP20X = module;
          BATTERY_AXP20X = module;
          AXP20X_POWER = module;
          MFD_AXP20X = yes;
          MFD_AXP20X_I2C = yes;
          REGULATOR_AXP20X = yes;
          AXP20X_ADC = module;
          TI_ADC081C = module;
          CRYPTO_LIB_ARC4 = yes; # FIXME
          CRC_CCITT = yes;


        };
      }
    ];

  systemd.services."serial-getty@ttyS0".enable = false;
}
