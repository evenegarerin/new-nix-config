{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.keepassxc ];

  programs.firefox.nativeMessagingHosts.packages = [ pkgs.keepassxc ];

  systemd.user.services.keepassxc = {
    description = "KeePassXC password manager";
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.writeShellScript "keepassxc-in-session" ''
        XDG_SESSION_ID=$(${pkgs.systemd}/bin/loginctl show-session auto -p Id --value) \
          exec ${pkgs.keepassxc}/bin/keepassxc
      ''}";
      Restart = "on-failure";
    };
  };
}
