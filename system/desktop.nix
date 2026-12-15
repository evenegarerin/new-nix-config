{ pkgs, ... }:

{
  security.polkit.enable = true;

  security.polkit.adminIdentities = [ "unix-user:0" ];

  services.udisks2.enable = true;
  services.gvfs.enable = true;
  services.dbus.enable = true;

  services.upower.enable = true;

  xdg.portal = {
    enable = true;

    config.common.default = [
      "hyprland"
      "gtk"
    ];

    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  environment.sessionVariables = {
    GTK_USE_PORTAL = "1";
    GDK_DEBUG = "portals";
    QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
  };
}
