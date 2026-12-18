{
  self,
  pkgs,
  darwinHosts,
  linuxHomes,
}: let
  inherit (pkgs) lib;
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
    managesGitAndSsh,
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
    assert check (home.home.username == user) "${name}: Home Manager user differs from primary user";
    assert check (home.home.homeDirectory == config.users.users.${user}.home) "${name}: Home Manager and system home directories differ";
    assert check (config.networking.hostName == hostname) "${name}: unexpected hostname";
    assert check (home.programs.git.enable == managesGitAndSsh) "${name}: unexpected Home Manager Git management";
    assert check (home.programs.ssh.enable == managesGitAndSsh) "${name}: unexpected Home Manager SSH management";
    assert check ((home.home.activation ? backupExistingGitconfig) == managesGitAndSsh) "${name}: unexpected ~/.gitconfig backup hook";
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
    managesGit,
    allowsInternalConfig,
  }: let
    cfg = self.homeConfigurations.${name};
    home = cfg.config;
    check = lib.assertMsg;
  in
    assert check (home.programs.ssh.enable == allowsInternalConfig) "${name}: unexpected Linux SSH management";
    assert check ((builtins.elem "/mnt/mac/run/agenix/git-work.gitconfig" (map (i: i.path) home.programs.git.includes)) == allowsInternalConfig) "${name}: unexpected work Git include";
    assert check ((builtins.elem "/mnt/mac/run/agenix/ssh-work.conf" home.programs.ssh.includes) == allowsInternalConfig) "${name}: unexpected work SSH include";
    assert check ((home.systemd.user.timers ? kinit-refresh) == allowsInternalConfig) "${name}: unexpected Kerberos timer";
    assert check (home.home.username == username) "${name}: unexpected Home Manager user";
    assert check (home.home.homeDirectory == "/home/${username}") "${name}: unexpected Home Manager home directory";
    assert check (home.programs.git.enable == managesGit) "${name}: unexpected Home Manager Git management";
    assert check ((home.home.activation ? backupExistingGitconfig) == managesGit) "${name}: unexpected ~/.gitconfig backup hook";
    assert check (home.programs.mise.package != null) "${name}: mise must be installed from nixpkgs on Linux";
    assert check (!(home.programs.atuin.enable && home.programs.fzf.enable) || home.programs.fzf.historyWidget.command == "") "${name}: fzf historyWidget must be disabled when Atuin owns Ctrl-R";
    assert check (allowsInternalConfig || !(hasInternalRef home)) "${name}: internal company reference leaked into shared configuration";
      pkgs.writeText "eval-${host}-${system}" (
        builtins.unsafeDiscardStringContext
        cfg.activationPackage.drvPath
      );
in
  lib.mapAttrs' (name: expect: {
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
