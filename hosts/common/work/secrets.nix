{
  inputs,
  lib,
  myvars,
  ...
}: {
  age.secrets =
    lib.genAttrs [
      "git-work.gitconfig"
      "go-work.env"
      "kinit-work.env"
      "kinit-work.keytab"
      "mise-work.toml"
      "ssh-work.conf"
    ] (name: {
      file = "${inputs.mysecrets}/${name}.age";
      owner = myvars.username;
      mode = "0400";
    });
}
