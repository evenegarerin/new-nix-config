{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    openbao
    secretspec
    glab
    devenv
    postman
    posting
  ];

  environment.variables.VAULT_ADDR = "https://secrets.progeek.de";
}
