{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.btop ];

  my.tuiApps.btop = {
    desktopName = "btop++";
    genericName = "System Monitor";
    categories = [
      "System"
      "Monitor"
    ];
  };

  my.links.".config/btop/btop.conf" = "btop/btop.conf";
}
