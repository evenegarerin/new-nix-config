{ config, pkgs, ... }:

{
  environment.systemPackages = [ pkgs.kitty ];

  my.terminal = "kitty";

  environment.variables.TERMINAL = config.my.terminal;

  my.links.".config/kitty" = "kitty";
}
