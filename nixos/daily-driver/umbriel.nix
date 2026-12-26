{pkgs, config, lib, ...}:
{
  options.daily-driver.umbriel = lib.mkEnableOption "Enable Umbriel";
  # everything needed for specifically Umbriel
  config = lib.mkIf config.daily-driver.umbriel {
    programs.umbriel.enable = true;
    program.noctalia = {
        enable = true;
        recommendedServices.enable = true;
    };

    environment.systemPackages = with pkgs; [
        noctalia
    ];

    services.displayManager.noctalia-greeter = {
        enable = true;
        settings = {
            cursor.size = 24;
            keyboard.layout = "us";
        };
    };
  };
}
