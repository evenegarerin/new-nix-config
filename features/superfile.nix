{
  config,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  superfile = "${pkgs-unstable.superfile}/bin/superfile";

  filechooserTerminal = "${config.my.terminal} --class superfile";

  filechooserWrapper = pkgs.writeShellScript "termfilechooser-wrapper" ''
    directory="$2"
    path="$4"
    out="$5"

    if [ "$directory" = "1" ]; then
      lastdir="$(${superfile} path-list --lastdir-file)"
      config="$(mktemp --suffix=.toml)"
      sed 's/^cd_on_quit *=.*/cd_on_quit = true/' "''${XDG_CONFIG_HOME:-$HOME/.config}/superfile/config.toml" > "$config"
      rm -f "$lastdir"
      ${filechooserTerminal} ${superfile} -c "$config" "$path"
      if [ -s "$lastdir" ]; then
        sed -e "s/^cd '//" -e "s/'$//" -e "s/'\\\\'''/'/g" "$lastdir" > "$out"
        rm -f "$lastdir"
      fi
      rm -f "$config"
    else
      ${filechooserTerminal} ${superfile} --chooser-file="$out" "$path"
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
  environment.systemPackages = [
    pkgs-unstable.superfile
    pkgs.zoxide
  ];

  my.tuiApps.superfile = {
    desktopName = "superfile";
    genericName = "File Manager";
    categories = [
      "System"
      "FileTools"
      "FileManager"
    ];
    command = "superfile %F";
    icon = "system-file-manager";
    mimeTypes = [ "inode/directory" ];
  };

  xdg.mime.defaultApplications."inode/directory" = [ "superfile.desktop" ];

  xdg.portal = {
    config.common."org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
    extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser ];
  };

  systemd.user.services.xdg-desktop-portal-termfilechooser.serviceConfig.ExecStart = [
    ""
    "${pkgs.xdg-desktop-portal-termfilechooser}/libexec/xdg-desktop-portal-termfilechooser -c ${filechooserConfig}"
  ];

  my.links = {
    ".config/superfile/config.toml" = "superfile/config.toml";
    ".config/superfile/hotkeys.toml" = "superfile/hotkeys.toml";
  };
}
