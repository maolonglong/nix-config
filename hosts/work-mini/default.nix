let
  hostname = "F24PQGGXPJ";
in {
  imports = [
    ../common/work/secrets.nix
  ];

  networking.hostName = hostname;
}
