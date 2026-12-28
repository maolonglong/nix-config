{
  # Distrust the root that signed a compromised eMudhra intermediate.
  # cacert 3.131.1 removed the three emSign roots from certdata.txt, leaving
  # only Comodo AAA Services root (still trusted for emailProtection).
  # nixpkgs blacklists it in the NixOS module (NixOS/nixpkgs#576390, #576347);
  # nix-darwin's default is empty, so the Nix CA bundle on these Macs still
  # trusts it. Drop once nix-darwin or cacert distrusts it by default.
  # Name is the CA label in Mozilla's certdata, as cacert expects.
  security.pki.caCertificateBlacklist = [
    "Comodo AAA Services root"
  ];

  security.pam.services.sudo_local = {
    touchIdAuth = true;
    # Let Touch ID work inside tmux/zellij.
    reattach = true;
  };

  # Home Manager routes github.com through ssh.github.com:443, and work hosts
  # check host keys strictly, so a Mac that only trusts github.com would lose
  # access to the private flake input after its first activation.
  # https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints
  programs.ssh.knownHosts."github.com" = {
    extraHostNames = ["[ssh.github.com]:443"];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
  };

  # Defense in depth if macOS Remote Login (sshd) is ever enabled.
  environment.etc."ssh/sshd_config.d/200-disable-password-auth.conf".text = ''
    PasswordAuthentication no
    KbdInteractiveAuthentication no
  '';
}
