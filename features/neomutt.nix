{ pkgs, ... }:

{
  environment.systemPackages = [
    pkgs.neomutt
    pkgs.libsecret
  ];

  my.links.".config/neomutt" = "neomutt";
}
