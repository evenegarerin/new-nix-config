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

  kbdLight = pkgs.writeShellScriptBin "kbd-light" ''
    bctl=${pkgs.brightnessctl}/bin/brightnessctl
    state="''${XDG_RUNTIME_DIR:-/tmp}/kbd-light"

    case "$1" in
      off)
        [ -d "$state" ] && exit 0
        mkdir -p "$state"
        for d in /sys/class/leds/*kbd_backlight*; do
          [ -e "$d" ] || continue
          name="''${d##*/}"
          cat "$d/brightness" > "$state/$name"
          $bctl -q -d "$name" set 0
        done
        ;;
      restore)
        [ -d "$state" ] || exit 0
        for f in "$state"/*; do
          [ -e "$f" ] || continue
          $bctl -q -d "''${f##*/}" set "$(cat "$f")"
        done
        rm -rf "$state"
        ;;
      *)
        echo "usage: kbd-light off|restore" >&2
        exit 1
        ;;
    esac
  '';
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

  security.pam.services.hyprlock = { };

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
    ++ [
      hyprlockWrapper
      kbdLight
    ]
    ++ (with pkgs-unstable; [
      hyprshot
      hyprmod
    ]);

  my.links.".config/hypr" = "hypr";
}
