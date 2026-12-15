let
  hostname = "CRWQCPJC7G";
in {
  imports = [
    ../common/work/secrets.nix
  ];

  networking.hostName = hostname;
}
