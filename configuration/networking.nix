{ pkgs, ... }:

{
  networking.hostName = "thinkpad";

  networking.networkmanager.enable = true;

  networking.networkmanager.connectionConfig = {
    "ipv6.dns-priority" = 90;
  };

  networking.networkmanager.dispatcherScripts = [
    {
      type = "basic";
      source = pkgs.writeShellScript "wifi-off-on-lan" ''
        nmcli=${pkgs.networkmanager}/bin/nmcli

        # Only react to wired interfaces going up or down
        case "$2" in up|down) ;; *) exit 0 ;; esac
        [ "$($nmcli -g GENERAL.TYPE device show "$1" 2>/dev/null)" = "ethernet" ] || exit 0

        if $nmcli -t -f TYPE,STATE device | grep -q '^ethernet:connected$'; then
          $nmcli radio wifi off
        else
          $nmcli radio wifi on
        fi
      '';
    }
  ];

  networking.resolvconf.extraOptions = [
    "timeout:1"
    "attempts:2"
  ];

  networking.firewall = {
    allowedTCPPorts = [
      53317 # localsend
    ];
    allowedUDPPorts = [
      53317 # localsend
    ];
  };
}
