{ config, lib, pkgs, ... }:

{
  environment.systemPackages = [ pkgs.nushell ];

  programs.zsh.promptInit = lib.mkAfter ''
    source ${config.my.configDir}/nushell/nushell.zsh
  '';
}
