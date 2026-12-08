{ pkgs, ... }:

{
  environment.systemPackages = [
    pkgs.lazygit
    pkgs.delta
  ];

  my.links.".config/lazygit" = "lazygit";
}
