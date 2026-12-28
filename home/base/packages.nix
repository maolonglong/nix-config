{pkgs, ...}: {
  home.packages = with pkgs; [
    # Everyday CLI
    age
    gh
    jq
    tldr
    cowsay
    glow
    fd
    (ripgrep.override {withPCRE2 = true;})
    just
    duf
    procs
    ast-grep
    tree
    htop
    fastfetch-unwrapped # The wrapper pulls in a whole Apple SDK on Darwin.
    rlwrap

    # Archives
    zip
    xz
    zstd
    unzipNLS
    p7zip

    # Network and remote work
    mtr
    iperf3
    dnsutils
    ldns
    socat
    nmap
    ipcalc
    mutagen
    cloudflared
    google-cloud-sdk

    # Build and measure
    gnumake
    hyperfine
    wrk
    scc
    commitizen
    prek
  ];
}
