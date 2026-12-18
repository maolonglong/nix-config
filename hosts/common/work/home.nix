{
  config,
  osConfig,
  pkgs,
  ...
}: let
  secrets = osConfig.age.secrets;
in {
  imports = [
    ./development.nix
    ./kinit-refresh.nix
  ];

  home = {
    file."Library/Application Support/go/env".source =
      config.lib.file.mkOutOfStoreSymlink secrets."go-work.env".path;

    packages = [
      pkgs.go_1_27
    ];
  };
}
