# LazyGit owns the terminal, so Delta cannot query its background over pipes.
# `defaults` is the macOS `defaults` command that reports the appearance, or
# null on hosts without one.
{
  pkgs,
  defaults,
}: let
  theme = pkgs.catppuccin.override {themeList = ["delta"];};
in
  pkgs.symlinkJoin {
    name = "delta-auto-theme";
    paths = [pkgs.delta];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/delta \
        ${
        if defaults != null
        then ''--run 'if ${defaults} read -g AppleInterfaceStyle </dev/null >/dev/null 2>&1; then set -- --features=catppuccin-mocha "$@"; else set -- --features=catppuccin-latte "$@"; fi' ''
        else "--add-flags --features=catppuccin-mocha"
      } \
        --add-flags "--config ${theme}/delta/catppuccin.gitconfig"
    '';
    inherit (pkgs.delta) meta version;
  }
