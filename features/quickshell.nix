{ pkgs, pkgs-unstable, ... }:

{
  environment.systemPackages = [
    pkgs-unstable.quickshell
    pkgs.jq
  ];

  my.links.".config/quickshell" = "quickshell";
}
