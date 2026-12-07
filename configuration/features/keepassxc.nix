{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.keepassxc ];

  programs.firefox.nativeMessagingHosts.packages = [ pkgs.keepassxc ];
}
