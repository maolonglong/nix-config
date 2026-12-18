{
  lib,
  pkgs,
  ...
}: {
  home.packages = with pkgs; [
    strace
    lsof
    file
    patchelf
    ncdu
  ];

  home.sessionVariables = {
    EDITOR = "vim";
    VISUAL = "vim";
    GOPATH = "$HOME/go";
  };

  programs = {
    git = {
      signing.key = null;
      settings.user.useConfigOnly = true;
    };
    mise.globalConfig.tools = {
      go = "1.27";
      # Limit the low-download exception to the version verified on macOS.
      "npm:@obelisk-apps/cli" = lib.mkForce {
        version = "0.4.0";
        allow_low_downloads = true;
      };
    };
    starship.settings.hostname.ssh_only = false;
  };
}
