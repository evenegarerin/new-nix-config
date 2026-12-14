{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  filechooserTerminal = "${lib.getExe pkgs.kitty} --class superfile";

  filechooserWrapper = pkgs.writeShellScript "termfilechooser-wrapper" ''
    directory="$2"
    path="$4"
    out="$5"

    superfile=${lib.getExe pkgs-unstable.superfile}

    if [ "$directory" = "1" ]; then
      lastdir="$($superfile path-list --lastdir-file)"
      config="$(mktemp --suffix=.toml)"
      sed 's/^cd_on_quit *=.*/cd_on_quit = true/' "''${XDG_CONFIG_HOME:-$HOME/.config}/superfile/config.toml" > "$config"
      rm -f "$lastdir"
      ${filechooserTerminal} $superfile -c "$config" "$path"
      if [ -s "$lastdir" ]; then
        sed -e "s/^cd '//" -e "s/'$//" -e "s/'\\\\'''/'/g" "$lastdir" > "$out"
        rm -f "$lastdir"
      fi
      rm -f "$config"
    else
      ${filechooserTerminal} $superfile --chooser-file="$out" "$path"
    fi
  '';

  filechooserConfig = pkgs.writeText "termfilechooser-config" ''
    [filechooser]
    cmd=${filechooserWrapper}
    default_dir=$HOME
    open_mode=suggested
    save_mode=suggested
  '';
in
{
  # Wayland session stack: compositor, greeter, portals, and the desktop auth/service agents.
  security.polkit.enable = true;

  security.polkit.adminIdentities = [ "unix-user:0" ];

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

  services.udisks2.enable = true;
  services.gvfs.enable = true;
  services.dbus.enable = true;

  services.upower.enable = true;

  services.blueman.enable = true;

  xdg.portal = {
    enable = true;

    config = {
      common = {
        default = [
          "hyprland"
          "gtk"
        ];
        "org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
      };
    };

    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-termfilechooser
    ];
  };

  environment.sessionVariables = {
    GTK_USE_PORTAL = "1";
    GDK_DEBUG = "portals";
    QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
  };

  systemd.user.services.xdg-desktop-portal-termfilechooser.serviceConfig.ExecStart = [
    ""
    "${pkgs.xdg-desktop-portal-termfilechooser}/libexec/xdg-desktop-portal-termfilechooser -c ${filechooserConfig}"
  ];
}
