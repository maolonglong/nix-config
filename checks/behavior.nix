{
  pkgs,
  self,
}: let
  home = self.homeConfigurations.orb-dev.config;
  delta = mode:
    import ../home/base/delta.nix {
      inherit pkgs;
      defaults = "${pkgs.coreutils}/bin/${mode}";
    };
in {
  delta-theme = pkgs.runCommand "delta-theme" {} ''
    export HOME="$TMPDIR" COLORTERM=truecolor
    cat > patch <<'EOF'
    diff --git a/test.txt b/test.txt
    --- a/test.txt
    +++ b/test.txt
    @@ -1 +1 @@
    -old
    +new
    EOF
    ${delta "false"}/bin/delta --paging=never < patch > light
    ${delta "true"}/bin/delta --paging=never < patch > dark
    grep new light | grep -F '48;2;204;225;205'
    grep new dark | grep -F '48;2;57;69;69'
    touch "$out"
  '';
  git-activation = pkgs.runCommand "git-activation" {} ''
    export HOME="$TMPDIR"
    check() {
      ( ${home.home.activation.checkLegacyGitConfig.data} )
    }
    check
    check
    echo original > "$HOME/.gitconfig.bak"
    echo local > "$HOME/.gitconfig"
    if check; then exit 1; fi
    grep -qx original "$HOME/.gitconfig.bak"
    grep -qx local "$HOME/.gitconfig"
    touch "$out"
  '';
  kerberos = pkgs.runCommand "kerberos" {} ''
    bash ${./kerberos.sh} ${../hosts/orb-dev/kinit-refresh.sh}
    touch "$out"
  '';
}
