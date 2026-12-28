{
  self,
  pkgs,
}: let
  inherit (pkgs) lib;

  # Spelled out instead of derived from the flake, so a host that is renamed,
  # dropped, or given the wrong profile fails its check.
  darwinHosts = {
    personal-mba = {
      username = "chensl";
      hostname = "chensl-mba";
      work = false;
    };
    work-mbp = {
      username = "bytedance";
      hostname = "CRWQCPJC7G";
      work = true;
    };
    work-mini = {
      username = "bytedance";
      hostname = "F24PQGGXPJ";
      work = true;
    };
  };

  linuxHomes = {
    orb-dev = {
      username = "user";
      work = true;
    };
    "dev@x86_64-linux" = {
      username = "dev";
      work = false;
    };
    "dev@aarch64-linux" = {
      username = "dev";
      work = false;
    };
  };

  hasInternalRef = home: let
    userSurface = builtins.toJSON {
      inherit (home.home) sessionPath sessionVariables;
      packages = map (p: p.pname or p.name or "") home.home.packages;
      mise = home.programs.mise.globalConfig;
      zsh = {
        inherit (home.programs.zsh) initContent envExtra shellAliases;
      };
      direnv = home.programs.direnv.config;
      git = home.programs.git.settings;
      ssh = home.programs.ssh.settings;
    };
  in
    builtins.match ".*(byted|bytebm).*" userSurface != null;

  # Discarding the context forces evaluation of the whole configuration without
  # making the check build it.
  evalOnly = name: drv: assertions:
    assert lib.all ({
      assertion,
      message,
    }:
      lib.assertMsg assertion "${name}: ${message}")
    assertions;
      pkgs.writeText "eval-${lib.strings.sanitizeDerivationName name}" (builtins.unsafeDiscardStringContext drv.drvPath);

  expect = assertion: message: {inherit assertion message;};

  homeAssertions = home: {
    username,
    work,
    secretsDir,
    ...
  }: let
    gitIncludes = map (i: i.path) home.programs.git.includes;
  in [
    (expect (home.home.username == username) "unexpected Home Manager user")
    (expect (builtins.elem "${secretsDir}/git-work.gitconfig" gitIncludes == work) "unexpected work Git include")
    (expect (builtins.elem "${secretsDir}/ssh-work.conf" home.programs.ssh.includes == work) "unexpected work SSH include")
    (expect ((home.programs.git.signing.key == null) == work) "unexpected signing key")
    (expect (home.xdg.configFile ? "mise/conf.d/work.toml" == work) "unexpected work mise file")
    (expect (home.programs.atuin.settings ? sync_address == work) "unexpected work sync address")
    (expect (home.programs.fzf.historyWidget.command == "") "fzf historyWidget must be disabled because Atuin owns Ctrl-R")
    (expect (work || !hasInternalRef home) "internal company reference leaked into shared configuration")
  ];

  evalDarwinConfiguration = name: expected @ {
    username,
    hostname,
    work,
  }: let
    inherit (self.darwinConfigurations.${name}) config;
    inherit (config.age) secrets;
    home = config.home-manager.users.${username};
    expectedSecrets =
      ["nix-access-tokens"]
      ++ lib.optionals work [
        "git-work.gitconfig"
        "go-work.env"
        "kinit-work.env"
        "kinit-work.keytab"
        "mise-work.toml"
        "ssh-work.conf"
      ];
  in
    evalOnly name config.system.build.toplevel (
      [
        (expect (config.system.primaryUser == username) "unexpected primary user")
        (expect (config.networking.hostName == hostname) "unexpected hostname")
        (expect (builtins.attrNames secrets == lib.sort builtins.lessThan expectedSecrets) "unexpected agenix secrets")
        (expect (lib.all (s: s.owner == username && s.mode == "0400") (builtins.attrValues secrets)) "unexpected secret permissions")
        (expect ((home.launchd.agents.kinit-refresh.enable or false) == work) "unexpected Kerberos refresh agent")
        (expect (home.programs.mise.package == null) "mise must come from Homebrew on Darwin")
      ]
      ++ homeAssertions home (expected // {secretsDir = "/run/agenix";})
    );

  evalHomeConfiguration = name: expected @ {work, ...}: let
    inherit (self.homeConfigurations.${name}) config activationPackage;
    goEnv = config.home.sessionVariables.GOENV or null;
    secretsDir = "/mnt/mac/run/agenix";
  in
    evalOnly name activationPackage (
      [
        (expect ((goEnv == "${secretsDir}/go-work.env") == work) "unexpected Go environment")
        (expect (config.programs.ssh.enable == work) "unexpected Linux SSH management")
        (expect (config.systemd.user.timers ? kinit-refresh == work) "unexpected Kerberos timer")
        (expect (config.programs.mise.package != null) "mise must be installed from nixpkgs on Linux")
      ]
      ++ homeAssertions config (expected // {inherit secretsDir;})
    );

  mkEvalChecks = evalConfiguration:
    lib.mapAttrs' (name: expected:
      lib.nameValuePair "${name}-eval" (evalConfiguration name expected));
in
  assert builtins.attrNames darwinHosts == builtins.attrNames self.darwinConfigurations;
  assert builtins.attrNames linuxHomes == builtins.attrNames self.homeConfigurations;
    import ./behavior.nix {inherit pkgs self;}
    // mkEvalChecks evalDarwinConfiguration darwinHosts
    // mkEvalChecks evalHomeConfiguration linuxHomes
