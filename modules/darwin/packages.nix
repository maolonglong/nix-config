{pkgs, ...}: {
  # Core system utilities only; interactive CLI tools live in `home/base/packages.nix`.
  environment.systemPackages = with pkgs; [
    gnugrep
    gnused
    gawk
    gnutar

    file
    findutils
    which
    rsync
  ];
}
