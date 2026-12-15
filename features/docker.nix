{ config, pkgs, ... }:

{
  virtualisation.docker.enable = true;

  users.users.${config.my.user}.extraGroups = [ "docker" ];

  environment.systemPackages = with pkgs; [
    docker
    lazydocker
  ];
}
