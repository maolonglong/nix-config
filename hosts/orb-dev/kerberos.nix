{
  pkgs,
  inputs,
  myvars,
  ...
}: let
  inherit (myvars) macSecrets;
  refresh = pkgs.writeShellScript "kinit-refresh" (builtins.readFile ./kinit-refresh.sh);
  krb5Config = "/mnt/mac/etc/krb5.conf";
in {
  home.sessionVariables.KRB5_CONFIG = krb5Config;
  home.packages = [
    (pkgs.writeShellScriptBin "kinit-work" ''
      set -eu
      source ${macSecrets}/kinit-work.env
      export KRB5_CONFIG=${krb5Config}
      exec /usr/bin/kinit -r 7d "''${PRINCIPAL:?missing work principal}"
    '')
  ];

  systemd.user = {
    services.kinit-refresh = {
      Unit.Description = "Renew or acquire a work Kerberos ticket";
      Service = {
        Type = "oneshot";
        Environment = [
          "KRB5_CONFIG=${krb5Config}"
          "WORK_SECRETS=${macSecrets}"
          "KEYTAB_VERSION=${builtins.hashFile "sha256" "${inputs.mysecrets}/kinit-work.keytab.age"}"
          "PATH=/usr/bin:/bin"
        ];
        StateDirectory = "kinit-refresh";
        ExecStart = refresh;
      };
    };
    timers.kinit-refresh = {
      Unit.Description = "Check Kerberos tickets every 30 minutes";
      Timer = {
        OnStartupSec = "1min";
        OnCalendar = "*-*-* *:00,30:00";
      };
      Install.WantedBy = ["timers.target"];
    };
  };
}
