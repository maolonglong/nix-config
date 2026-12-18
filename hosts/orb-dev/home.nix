{
  lib,
  pkgs,
  ...
}: {
  imports = [
    (import ../common/work/development.nix {secretPath = name: "/mnt/mac/run/agenix/${name}";})
    ../common/work/atuin.nix
    ./kerberos.nix
  ];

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
    GOENV = "/mnt/mac/run/agenix/go-work.env";
  };

  programs = {
    git = {
      settings.user.useConfigOnly = true;
    };
    ssh.settings."github.com".HostKeyAlias = "github.com";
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
