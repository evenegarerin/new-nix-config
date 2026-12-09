{ pkgs, ... }:

let
  waitForUnlock = pkgs.writeShellScript "espanso-wait-for-unlock" ''
    while [ "$(${pkgs.systemd}/bin/loginctl show-session auto -p LockedHint --value)" = yes ]; do
      ${pkgs.coreutils}/bin/sleep 1
    done
  '';
in
{
  services.espanso = {
    enable = true;
    package = pkgs.espanso-wayland;
  };

  systemd.user.services.espanso.serviceConfig = {
    ExecStartPre = "${waitForUnlock}";
    TimeoutStartSec = "infinity";
  };

  my.links = {
    ".config/espanso/config/default.yml" = "espanso/config/default.yml";
    ".config/espanso/match/base.yml" = "espanso/match/base.yml";
  };
}
