{pkgs, ...}: {
  launchd.agents.mutagen = {
    enable = true;
    config = {
      ProgramArguments = [
        "${pkgs.mutagen}/bin/mutagen"
        "daemon"
        "run"
      ];
      EnvironmentVariables = {
        PATH = "/usr/bin:/bin:/usr/sbin:/sbin";
      };
      RunAtLoad = true;
      KeepAlive = {
        Crashed = true;
        SuccessfulExit = false;
      };
      ProcessType = "Background";
    };
  };
}
