{
  stdenvNoCC,
  python3,
  fetchFromGitHub,
  lib,
}:
stdenvNoCC.mkDerivation {
  pname = "techo";

  version = "0-unstable-09-16-2024";

  src = fetchFromGitHub {
    owner = "nwp8861";
    repo = "techo";
    rev = "main";
    hash = "sha256-IPgF/C5IlxnUnztVXgWmJZ+YE+rOAuKnoUr1GIMs7Lw=";
  };

  installPhase = ''
    mkdir -p $out/bin
    cp techo.py $out/bin
    echo "${lib.getExe python3} $out/bin/techo.py \$@" >$out/bin/techo
    chmod +x $out/bin/techo
  '';

  meta = {
    maintainers = [ lib.maintainers.EarthGman ];
    homepage = "https://github.com/nwp8861/techo";
    mainProgram = "techo";
    license = lib.licenses.mit;
  };
}
