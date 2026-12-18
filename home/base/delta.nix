{
  pkgs,
  defaults,
}: let
  catppuccinDelta = pkgs.fetchFromGitHub {
    owner = "catppuccin";
    repo = "delta";
    rev = "74b47a345638a2f19b3e5bdb9d7e4984066f9ac7";
    hash = "sha256-NjqqB/BHqduiNWKeksiRZUMfjRUodJlsVu1yaEIZRsM=";
  };
in
  pkgs.symlinkJoin {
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
  }
