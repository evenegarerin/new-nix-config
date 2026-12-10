{ lib, pkgs, ... }:

let
  startAfterUnlock = pkgs.writeShellScript "espanso-start-after-unlock" ''
    while [ "$(${pkgs.systemd}/bin/loginctl show-session auto -p LockedHint --value)" = yes ]; do
      ${pkgs.coreutils}/bin/sleep 1
    done
    exec /run/wrappers/bin/espanso daemon
  '';
in
{
  services.espanso = {
    enable = true;
    package = pkgs.espanso-wayland;
  };

  systemd.user.services.espanso.serviceConfig.ExecStart = lib.mkForce "${startAfterUnlock}";

  my.links = {
    ".config/espanso/config/default.yml" = "espanso/config/default.yml";
    ".config/espanso/match/base.yml" = "espanso/match/base.yml";
  };
}
