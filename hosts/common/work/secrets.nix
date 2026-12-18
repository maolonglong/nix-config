{
  inputs,
  myvars,
  ...
}: let
  inherit (inputs) mysecrets;
  mkWorkSecret = file: {
    file = "${mysecrets}/${file}";
    owner = myvars.username;
    mode = "0400";
  };
in {
  age.secrets = {
    "mise-work.toml" = mkWorkSecret "mise-work.toml.age";
    "git-work.gitconfig" = mkWorkSecret "git-work.gitconfig.age";
    "ssh-work.conf" = mkWorkSecret "ssh-work.conf.age";
    "go-work.env" = mkWorkSecret "go-work.env.age";
    "kinit-work.env" = mkWorkSecret "kinit-work.env.age";
    "kinit-work.keytab" = mkWorkSecret "kinit-work.keytab.age";
  };
}
