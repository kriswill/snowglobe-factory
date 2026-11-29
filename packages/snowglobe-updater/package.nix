{
  flake,

  stdenvNoCC,
  makeDesktopItem,
  copyDesktopItems,
  lib,
}:
let
  description = "Check for snowglobe-factory updates.";
in
stdenvNoCC.mkDerivation {
  pname = "snowglobe-updater";

  version = "1.0";

  src = flake + "/lib/scripts";

  dontUnpack = true;

  desktopItems = lib.singleton (makeDesktopItem {
    name = "snowglobe-updater";
    desktopName = "Snowglobe Updater";
    comment = description;
    terminal = true;
    exec = "snowglobe-updater";
    type = "Application";
    icon = "utilities-terminal";
  });

  nativeBuildInputs = [ copyDesktopItems ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp $src/snowglobe-updater.sh $out/bin/snowglobe-updater

    runHook postInstall
  '';

  meta = {
    inherit description;
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.EarthGman ];
    mainProgram = "snowglobe-updater";
  };
}
