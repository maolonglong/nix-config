{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  secretPath = name:
    if pkgs.stdenv.hostPlatform.isDarwin
    then osConfig.age.secrets.${name}.path
    else "/mnt/mac/run/agenix/${name}";
in {
  programs = {
    git = {
      signing.key = null;
      includes = lib.mkBefore [
        {
          path = secretPath "git-work.gitconfig";
        }
      ];
    };

    ssh = {
      enable = true;
      enableDefaultConfig = false;
      includes =
        lib.optional pkgs.stdenv.hostPlatform.isDarwin "~/.orbstack/ssh/config"
        ++ [
          (secretPath "ssh-work.conf")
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
    config.lib.file.mkOutOfStoreSymlink (secretPath "mise-work.toml");

  home = {
    sessionPath = [
      "${config.home.homeDirectory}/.bytebm/bin"
    ];

    sessionVariables = rec {
      GOPATH = "${config.home.homeDirectory}/go";
      GOBIN = "${GOPATH}/bin";
    };
  };
}
