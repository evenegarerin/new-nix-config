{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.fzf ];

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;

    interactiveShellInit = ''
      source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh
    '';
  };

  my.links.".zshrc" = "zsh/.zshrc";
}
