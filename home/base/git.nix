{
  config,
  lib,
  myvars,
  pkgs,
  ...
}: let
  # LazyGit owns the terminal, so Delta cannot query its background over pipes.
  defaults =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "/usr/bin/defaults"
    else if myvars.isOrbStack or false
    then "/usr/local/bin/macctl run /mnt/mac/usr/bin/defaults"
    else null;
  catppuccinDelta = pkgs.fetchFromGitHub {
    owner = "catppuccin";
    repo = "delta";
    rev = "74b47a345638a2f19b3e5bdb9d7e4984066f9ac7";
    hash = "sha256-NjqqB/BHqduiNWKeksiRZUMfjRUodJlsVu1yaEIZRsM=";
  };
in {
  # `programs.git` writes `~/.config/git/config`; a stray `~/.gitconfig` would
  # silently shadow it.
  home.activation.backupExistingGitconfig = lib.mkIf config.programs.git.enable (
    lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [[ -e "$HOME/.gitconfig" ]]; then
        run mv $VERBOSE_ARG "$HOME/.gitconfig" "$HOME/.gitconfig.bak"
      fi
    ''
  );

  home.packages = [pkgs.git-extras];

  programs.git = {
    enable = lib.mkDefault true;
    signing.key = lib.mkDefault "80263B1A6D611DE4";
    includes = [
      {
        path = "~/.config/git/local.gitconfig";
      }
    ];

    settings =
      lib.optionalAttrs (myvars.useremail != null) {
        user = {
          name = myvars.userfullname;
          email = myvars.useremail;
        };
      }
      // {
        branch.sort = "-committerdate";
        color.ui = true;
        column.ui = "auto";
        core.editor = "vim";
        fetch = {
          prune = true;
          pruneTags = true;
          all = true;
        };
        help.autocorrect = "prompt";
        init.defaultBranch = "main";
        log.date = "format-local:%Y-%m-%d %H:%M:%S";
        merge.conflictstyle = "zdiff3";
        pull.rebase = true;
        push = {
          default = "simple";
          autoSetupRemote = true;
          followTags = true;
        };
        rebase = {
          autoSquash = true;
          autoStash = true;
          updateRefs = true;
        };
        rerere = {
          enabled = true;
          autoupdate = true;
        };
        tag.sort = "version:refname";
      };

    lfs.enable = true;

    ignores = [
      "*~"
      ".DS_Store"
      "**/*.local.*"
      ".alma-snapshots"
    ];
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    package = pkgs.symlinkJoin {
      name = "delta-auto-theme";
      paths = [pkgs.delta];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild =
        if defaults != null
        then ''
          wrapProgram $out/bin/delta \
            --run 'if ${defaults} read -g AppleInterfaceStyle </dev/null >/dev/null 2>&1; then set -- --features=catppuccin-mocha "$@"; else set -- --features=catppuccin-latte "$@"; fi' \
            --add-flags "--config ${catppuccinDelta}/catppuccin.gitconfig"
        ''
        else ''
          wrapProgram $out/bin/delta \
            --add-flags "--features=catppuccin-mocha --config ${catppuccinDelta}/catppuccin.gitconfig"
        '';
      inherit (pkgs.delta) meta version;
    };
  };
}
