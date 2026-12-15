{ pkgs, pkgs-unstable, ... }:

{
  environment.systemPackages = [
    pkgs-unstable.claude-code
    pkgs.jq
  ];

  my.links = {
    ".claude/keybindings.json" = "claude/keybindings.json";
    ".claude/statusline.sh" = "claude/statusline.sh";
  };
}
