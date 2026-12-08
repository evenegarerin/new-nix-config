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
      ExecStart = "${pkgs.keepassxc}/bin/keepassxc --minimized";
      Restart = "on-failure";
    };
  };
}
