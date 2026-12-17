{ config, lib, pkgs, ... }:

{
  environment.systemPackages = [ pkgs.kitty ];

  my.terminal = lib.getExe pkgs.kitty;

  environment.variables.TERMINAL = config.my.terminal;

  my.links.".config/kitty" = "kitty";
}
