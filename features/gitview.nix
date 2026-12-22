{ pkgs, ... }:

{
  environment.systemPackages = [ (pkgs.callPackage ../selfBuild/gitview.nix { }) ];
}
