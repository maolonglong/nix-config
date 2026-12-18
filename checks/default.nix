{
  self,
  pkgs,
}: let
  inherit (pkgs) lib;
  darwinHosts = {
    personal-mba = {
      username = "chensl";
      hostname = "chensl-mba";
      allowsInternalConfig = false;
    };
    work-mbp = {
      username = "bytedance";
      hostname = "CRWQCPJC7G";
      allowsInternalConfig = true;
    };
    work-mini = {
      username = "bytedance";
      hostname = "F24PQGGXPJ";
      allowsInternalConfig = true;
    };
  };

  linuxHomes = {
    orb-dev = {
      host = "orb-dev";
      system = "aarch64-linux";
      username = "user";
      allowsInternalConfig = true;
    };
    "dev@x86_64-linux" = {
      host = "linux-dev";
      system = "x86_64-linux";
      username = "dev";
      allowsInternalConfig = false;
    };
    "dev@aarch64-linux" = {
      host = "linux-dev";
      system = "aarch64-linux";
      username = "dev";
      allowsInternalConfig = false;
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

  evalDarwinConfiguration = name: {
    username,
    hostname,
    allowsInternalConfig,
    ...
  }: let
    config = self.darwinConfigurations.${name}.config;
    user = config.system.primaryUser;
    home = config.home-manager.users.${user};
    check = lib.assertMsg;
    work = allowsInternalConfig;
    secrets = config.age.secrets;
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
    assert check (builtins.attrNames secrets == lib.sort builtins.lessThan expectedSecrets) "${name}: unexpected agenix secrets";
    assert check (lib.all (s: s.owner == user && s.mode == "0400") (builtins.attrValues secrets)) "${name}: unexpected secret permissions";
    assert check ((home.launchd.agents.kinit-refresh.enable or false) == work) "${name}: unexpected Kerberos refresh agent";
    assert check ((home.programs.git.signing.key == null) == work) "${name}: unexpected signing key";
    assert check ((builtins.elem "/run/agenix/git-work.gitconfig" (map (i: i.path) home.programs.git.includes)) == work) "${name}: unexpected Git include";
    assert check ((builtins.elem "/run/agenix/ssh-work.conf" home.programs.ssh.includes) == work) "${name}: unexpected SSH include";
    assert check (user == username) "${name}: unexpected primary user";
    assert check ((home.xdg.configFile ? "mise/conf.d/work.toml") == allowsInternalConfig) "${name}: unexpected work mise file";
    assert check ((home.programs.atuin.settings ? sync_address) == allowsInternalConfig) "${name}: unexpected work sync address";
    assert check (home.home.username == user) "${name}: Home Manager user differs from primary user";
    assert check (home.home.homeDirectory == config.users.users.${user}.home) "${name}: Home Manager and system home directories differ";
    assert check (config.networking.hostName == hostname) "${name}: unexpected hostname";
    assert check home.programs.git.enable "${name}: unexpected Home Manager Git management";
    assert check home.programs.ssh.enable "${name}: unexpected Home Manager SSH management";
    assert check (home.programs.mise.package == null) "${name}: mise must come from Homebrew on Darwin";
    assert check (!(home.programs.atuin.enable && home.programs.fzf.enable) || home.programs.fzf.historyWidget.command == "") "${name}: fzf historyWidget must be disabled when Atuin owns Ctrl-R";
    assert check (allowsInternalConfig || !(hasInternalRef home)) "${name}: internal company reference leaked into shared configuration";
      pkgs.writeText "eval-${name}" (
        builtins.unsafeDiscardStringContext
        config.system.build.toplevel.drvPath
      );

  evalHomeConfiguration = name: {
    host,
    system,
    username,
    allowsInternalConfig,
  }: let
    cfg = self.homeConfigurations.${name};
    home = cfg.config;
    check = lib.assertMsg;
  in
    assert check ((home.home.sessionVariables.GOENV or null)
      == (
        if allowsInternalConfig
        then "/mnt/mac/run/agenix/go-work.env"
        else null
      )) "${name}: unexpected Go environment";
    assert check (home.programs.ssh.enable == allowsInternalConfig) "${name}: unexpected Linux SSH management";
    assert check ((builtins.elem "/mnt/mac/run/agenix/git-work.gitconfig" (map (i: i.path) home.programs.git.includes)) == allowsInternalConfig) "${name}: unexpected work Git include";
    assert check ((builtins.elem "/mnt/mac/run/agenix/ssh-work.conf" home.programs.ssh.includes) == allowsInternalConfig) "${name}: unexpected work SSH include";
    assert check ((home.systemd.user.timers ? kinit-refresh) == allowsInternalConfig) "${name}: unexpected Kerberos timer";
    assert check ((home.xdg.configFile ? "mise/conf.d/work.toml") == allowsInternalConfig) "${name}: unexpected work mise file";
    assert check ((home.programs.atuin.settings ? sync_address) == allowsInternalConfig) "${name}: unexpected work sync address";
    assert check (home.home.username == username) "${name}: unexpected Home Manager user";
    assert check (home.home.homeDirectory == "/home/${username}") "${name}: unexpected Home Manager home directory";
    assert check home.programs.git.enable "${name}: unexpected Home Manager Git management";
    assert check (home.programs.mise.package != null) "${name}: mise must be installed from nixpkgs on Linux";
    assert check (!(home.programs.atuin.enable && home.programs.fzf.enable) || home.programs.fzf.historyWidget.command == "") "${name}: fzf historyWidget must be disabled when Atuin owns Ctrl-R";
    assert check (allowsInternalConfig || !(hasInternalRef home)) "${name}: internal company reference leaked into shared configuration";
      pkgs.writeText "eval-${host}-${system}" (
        builtins.unsafeDiscardStringContext
        cfg.activationPackage.drvPath
      );
in
  assert builtins.attrNames darwinHosts == builtins.attrNames self.darwinConfigurations;
  assert builtins.attrNames linuxHomes == builtins.attrNames self.homeConfigurations;
    import ./behavior.nix {inherit pkgs self;}
    // lib.mapAttrs' (name: expect: {
      name = "${name}-eval";
      value = evalDarwinConfiguration name expect;
    })
    darwinHosts
    // lib.mapAttrs' (name: expect: {
      name =
        if name == expect.host
        then "${name}-eval"
        else "${expect.host}-${expect.system}-eval";
      value = evalHomeConfiguration name expect;
    })
    linuxHomes
