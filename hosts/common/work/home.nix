{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}: let
  secrets = osConfig.age.secrets;
in {
  imports = [
    (lib.modules.importApply ./development.nix {secretPath = name: secrets.${name}.path;})
    ./atuin.nix
    ./kinit-refresh.nix
  ];

  programs.ssh.includes = lib.mkBefore ["~/.orbstack/ssh/config"];
  home = {
    file."Library/Application Support/go/env".source =
      config.lib.file.mkOutOfStoreSymlink secrets."go-work.env".path;
    packages = [pkgs.go_1_27];
  };
}
