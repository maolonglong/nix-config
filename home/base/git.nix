{
  pkgs,
  myvars,
  lib,
  ...
}: let
  # LazyGit owns the terminal, so Delta cannot query its background over pipes.
  defaults =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "/usr/bin/defaults"
    else if myvars.isOrbStack or false
    then "/usr/local/bin/macctl run /mnt/mac/usr/bin/defaults"
    else null;
in {
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    package = import ./delta.nix {inherit pkgs defaults;};
  };

  home.activation.checkLegacyGitConfig = lib.hm.dag.entryBefore ["writeBoundary"] (builtins.readFile ./check-git-config.sh);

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
}
