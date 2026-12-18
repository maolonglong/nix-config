{
  lib,
  pkgs,
  ...
}: let
  darwin = pkgs.stdenv.hostPlatform.isDarwin;
  # OrbStack forwards the guest listener to macOS.
  port =
    if darwin
    then "18889"
    else "18888";
  command = [
    "/usr/bin/ssh"
    "-NT"
    "-S"
    "none"
    "-o"
    "ControlMaster=no"
    "-o"
    "ControlPersist=no"
    "-o"
    "BatchMode=yes"
    "-o"
    "StrictHostKeyChecking=yes"
    "-o"
    "ExitOnForwardFailure=yes"
    "-o"
    "ConnectTimeout=10"
    "-o"
    "ServerAliveInterval=30"
    "-o"
    "ServerAliveCountMax=3"
    "-L"
    "127.0.0.1:${port}:127.0.0.1:8888"
    "devbox"
  ];
in {
  programs.atuin.settings = {
    auto_sync = true;
    sync_frequency = "5m";
    sync_address = "http://127.0.0.1:${port}";
    enter_accept = true;
  };
  launchd.agents.atuin-devbox = lib.mkIf darwin {
    enable = true;
    config = {
      ProgramArguments = command;
      KeepAlive = true;
      ThrottleInterval = 30;
      RunAtLoad = true;
    };
  };
  systemd.user.services.atuin-devbox = lib.mkIf (!darwin) {
    Unit = {
      Description = "SSH tunnel to the Atuin sync server on devbox";
      StartLimitIntervalSec = 0;
    };
    Service = {
      ExecStart = lib.concatStringsSep " " command;
      Restart = "always";
      RestartSec = 30;
    };
    Install.WantedBy = ["default.target"];
  };
}
