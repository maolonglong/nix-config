{secretPath}: {
  config,
  lib,
  ...
}: {
  imports = [../ssh.nix];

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
      includes = [
        (secretPath "ssh-work.conf")
        "~/.ssh/config.local"
      ];
      settings = {
        "github.com" = {
          ServerAliveInterval = 60;
          ServerAliveCountMax = 30;
          StrictHostKeyChecking = "yes";
        };
        "*" = {
          GSSAPIAuthentication = true;
          GSSAPIDelegateCredentials = false;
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
