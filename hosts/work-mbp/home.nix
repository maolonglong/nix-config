{
  config,
  inputs,
  pkgs,
  ...
}: {
  programs = {
    ssh.enable = false;
    git.enable = false;

    mise.globalConfig.tools = {
      "npm:@larksuite/cli" = "latest";
      "npm:@fission-ai/openspec" = "latest";
    };
  };

  # Internal registry and company npm CLIs live in the private `mysecrets` repo.
  xdg.configFile."mise/conf.d/work.toml".source = "${inputs.mysecrets}/mise-work.toml";

  home = {
    # Not `programs.go`: it would manage ~/Library/Application Support/go/env,
    # which holds this machine's company Go settings.
    packages = [
      pkgs.go_1_27
    ];

    sessionPath = [
      "${config.home.homeDirectory}/.bytebm/bin"
    ];

    sessionVariables = rec {
      GOPATH = "${config.home.homeDirectory}/go";
      GOBIN = "${GOPATH}/bin";
    };
  };
}
