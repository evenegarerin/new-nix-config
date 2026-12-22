{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule rec {
  pname = "gitview";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "tamnd";
    repo = "gitview";
    rev = "v${version}";
    hash = "sha256-yRcGeb+91qxvqqJfNprQnbHhusbbdbMbrooR7YnMvKA=";
  };

  vendorHash = "sha256-uASXRkv/ED3C9i67IQe890533rwaqFMFFGiZBWhbNIU=";

  subPackages = [ "cmd/gitview" ];

  ldflags = [
    "-s"
    "-w"
  ];

  meta = {
    description = "Read-only GitHub-style web UI for browsing git repositories";
    homepage = "https://github.com/tamnd/gitview";
    license = lib.licenses.mit;
    mainProgram = "gitview";
  };
}
