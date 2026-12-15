{ pkgs, ... }:

{
  environment.systemPackages = [
    pkgs.lazygit
    pkgs.delta
    pkgs.git
  ];

  my.links.".config/lazygit" = "lazygit";
}
