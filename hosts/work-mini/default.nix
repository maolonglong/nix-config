let
  hostname = "F24PQGGXPJ";
in {
  imports = [
    ../work-mbp/secrets.nix
  ];

  networking.hostName = hostname;
}
