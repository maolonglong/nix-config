{
  lib,
  myvars,
  pkgs,
  ...
}: let
  secretPath = name: "${myvars.macSecrets}/${name}";
in {
  imports = [
    (lib.modules.importApply ../common/work/development.nix {inherit secretPath;})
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

  home.sessionVariables.GOENV = secretPath "go-work.env";

  programs = {
    delta.package = import ../../home/base/delta.nix {
      inherit pkgs;
      defaults = "/usr/local/bin/macctl run /mnt/mac/usr/bin/defaults";
    };
    git.settings.user.useConfigOnly = true;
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
