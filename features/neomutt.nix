{ pkgs, ... }:

{
  imports = [ ./keepassxc.nix ];

  environment.systemPackages = [
    pkgs.neomutt
    pkgs.libsecret
  ];

  my.links.".config/neomutt" = "neomutt";
}
