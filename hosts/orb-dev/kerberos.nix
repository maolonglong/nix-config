{pkgs, ...}: let
  krb5Config = "/mnt/mac/etc/krb5.conf";
in {
  home.sessionVariables.KRB5_CONFIG = krb5Config;
  home.packages = [
    (pkgs.writeShellScriptBin "kinit-work" ''
      set -eu
      source /mnt/mac/run/agenix/kinit-work.env
      export KRB5_CONFIG=${krb5Config}
      exec /usr/bin/kinit -r 7d "''${PRINCIPAL:?missing work principal}"
    '')
  ];

  systemd.user = {
    services.kinit-refresh = {
      Unit.Description = "Renew an existing Debian Kerberos ticket";
      Service = {
        Type = "oneshot";
        Environment = "KRB5_CONFIG=${krb5Config}";
        ExecCondition = "/usr/bin/klist -s";
        ExecStart = "/usr/bin/kinit -R";
      };
    };
    timers.kinit-refresh = {
      Unit.Description = "Check Kerberos renewal hourly";
      Timer.OnCalendar = "hourly";
      Install.WantedBy = ["timers.target"];
    };
  };
}
