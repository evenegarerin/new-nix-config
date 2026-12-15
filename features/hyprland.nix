{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  hyprlockWrapper = lib.hiPrio (
    pkgs.writeShellScriptBin "hyprlock" ''
      set_locked_hint() {
        ${pkgs.systemd}/bin/busctl call org.freedesktop.login1 /org/freedesktop/login1/session/auto \
          org.freedesktop.login1.Session SetLockedHint b "$1" || true
      }

      ${pkgs.hyprlock}/bin/hyprlock "$@" &
      pid=$!
      set_locked_hint true
      ${pkgs.systemd}/bin/loginctl lock-session
      wait "$pid"
      status=$?
      set_locked_hint false
      exit "$status"
    ''
  );
in
{
  imports = [
    ../selfBuild/hyprland-session-restore.nix
    ./kitty.nix
    ./quickshell.nix
    ./swaync.nix
    ./walker.nix
  ];

  programs.hyprland = {
    enable = true;
    withUWSM = true;
    package = pkgs-unstable.hyprland;
    portalPackage = pkgs-unstable.xdg-desktop-portal-hyprland;
  };

  services.hyprland-session-restore.enable = true;

  services.greetd = {
    enable = true;
    settings = {
      initial_session = {
        command = "uwsm start -e -D Hyprland -- hyprland.desktop -- --locked-cmd hyprlock";
        user = config.my.user;
      };
      default_session = {
        command = "${lib.getExe pkgs.tuigreet} --time --remember --cmd 'uwsm start -e -D Hyprland -- hyprland.desktop'";
        user = "greeter";
      };
    };
  };

  environment.systemPackages =
    (with pkgs; [
      hyprcursor
      hyprpaper
      hyprlock
      hypridle
      playerctl
      brightnessctl
      wl-clipboard
      wl-clip-persist
      udiskie
      networkmanagerapplet
      cmd-polkit
      blueman
    ])
    ++ [ hyprlockWrapper ]
    ++ (with pkgs-unstable; [
      hyprshot
      hyprmod
    ]);

  my.links.".config/hypr" = "hypr";
}
