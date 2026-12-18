{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  kinitRefresh = pkgs.writeShellApplication {
    name = "kinit-auto-refresh";
    runtimeInputs = [pkgs.jq];
    text = builtins.readFile ./kinit-refresh.sh;
  };
in {
  launchd.agents.kinit-refresh = {
    enable = true;
    config = {
      Label = "org.nix-community.home.kinit-refresh";
      ProgramArguments = [
        (lib.getExe kinitRefresh)
        osConfig.age.secrets."kinit-work.env".path
      ];
      LimitLoadToSessionType = "Aqua";
      RunAtLoad = true;
      StartInterval = 1800;
      WatchPaths = ["/private/var/run/resolv.conf"];
      ThrottleInterval = 60;
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/kinit-refresh.log";
    };
  };
}
