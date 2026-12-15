let
  hostname = "CRWQCPJC7G";
in {
  imports = [
    ./secrets.nix
  ];

  networking.hostName = hostname;
}
