{ 
  stdenv,
  fetchFromGitHub, 
}:
let
  version = "2.0.0";
in
stdenv.mkDerivation {
  name = "zapret-data";
  inherit version;

  src = fetchFromGitHub {
    owner = "Flowseal";
    repo = "zapret-discord-youtube";
    tag = version;
    hash = "sha256-9227bf569827cb7deb9b36a0fcc63f1616539d252b3e18d1a1307e9c3f2366e3";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/zapret-data
    cp bin/quic_initial_www_google_com.bin $out/share/zapret-data/
    cp bin/tls_clienthello_www_google_com.bin $out/share/zapret-data/
    cp ipset-discord.txt $out/share/zapret-data/
    cp list-discord.txt $out/share/zapret-data/
    cp list-general.txt $out/share/zapret-data/

    runHook postInstall
  '';
}