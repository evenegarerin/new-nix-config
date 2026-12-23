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
        marker=/var/lib/NetworkManager/wifi-off-on-lan

        case "$2" in up|down) ;; *) exit 0 ;; esac

        if $nmcli -t -f TYPE,STATE device | grep -q '^ethernet:connected$'; then
          if [ "$($nmcli radio wifi)" = enabled ]; then
            touch "$marker"
            $nmcli radio wifi off
          fi
        elif [ -e "$marker" ]; then
          rm "$marker"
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
