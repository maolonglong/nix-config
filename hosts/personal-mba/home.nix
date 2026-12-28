{lib, ...}: {
  imports = [../common/ssh.nix];

  programs.go = {
    enable = true;
    env.GOPRIVATE = [
      "github.com/maolonglong"
      "go.chensl.me"
    ];
  };

  home.sessionVariables.GOPROXY = lib.concatStringsSep "|" [
    "https://goproxy.cn"
    "https://goproxy.io"
    "https://proxy.golang.org"
    "direct"
  ];
}
