{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  secrets = osConfig.age.secrets;
in {
  imports = [
    ./kinit-refresh.nix
  ];

  programs = {
    git = {
      signing.key = null;
      includes = lib.mkBefore [
        {
          path = secrets."git-work.gitconfig".path;
        }
      ];
    };

    ssh = {
      enable = true;
      enableDefaultConfig = false;
      includes = [
        "~/.orbstack/ssh/config"
        secrets."ssh-work.conf".path
        "~/.ssh/config.local"
      ];
      settings = {
        "github.com" = {
          HostName = "ssh.github.com";
          Port = 443;
          User = "git";
          AddressFamily = "inet";
          ServerAliveInterval = 60;
          ServerAliveCountMax = 30;
          StrictHostKeyChecking = "yes";
        };
        "*" = {
          GSSAPIAuthentication = true;
          GSSAPIDelegateCredentials = false;
          ForwardAgent = false;
          AddKeysToAgent = "no";
          Compression = false;
          ServerAliveInterval = 0;
          ServerAliveCountMax = 3;
          HashKnownHosts = false;
          UserKnownHostsFile = "~/.ssh/known_hosts";
          ControlMaster = "no";
          ControlPath = "~/.ssh/master-%r@%n:%p";
          ControlPersist = "no";
        };
      };
    };

    mise.globalConfig.tools = {
      "npm:@larksuite/cli" = "latest";
      "npm:@fission-ai/openspec" = "latest";
    };
  };

  # Decrypted by agenix at runtime into /run/agenix so no internal hostnames,
  # registries, or package names enter the Nix store.
  xdg.configFile."mise/conf.d/work.toml".source =
    config.lib.file.mkOutOfStoreSymlink secrets."mise-work.toml".path;

  home = {
    file."Library/Application Support/go/env".source =
      config.lib.file.mkOutOfStoreSymlink secrets."go-work.env".path;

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
