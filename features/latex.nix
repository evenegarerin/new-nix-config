{ pkgs, ... }:

{
  environment.systemPackages = [
    (pkgs.texliveSmall.withPackages (
      ps: with ps; [
        latexmk
        tcolorbox
        newverbs
        enumitem
        framed
        pgf
        environ
        tikzfill
        pdfcol
        listings
        listingsutf8
        xurl
        selnolig
        latexindent
        hyphenat
      ]
    ))
  ];
}
