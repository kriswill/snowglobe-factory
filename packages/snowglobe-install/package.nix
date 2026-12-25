{
  flake,

  lib,
  writeShellApplication,
  gitMinimal,
  gnused,
  disko,
  sops,
  age,
  openssh,
  fzf,
}:
writeShellApplication {
  name = "install.sh";
  bashOptions = [ ];
  checkPhase = "";
  text = lib.replaceString "#!/bin/sh" "" (
    builtins.readFile (flake + "/lib/scripts/snowglobe-install.sh")
  );
  runtimeInputs = [
    gitMinimal
    fzf
    openssh
    disko
    sops
    age
    gnused
  ];

  derivationArgs = rec {
    pname = "snowglobe-install";
    name = "${pname}-${version}";
    version = "1.0";
  };

  meta = {
    description = "Snowglobe-factory live-iso installation / recovery script.";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.EarthGman ];
    mainProgram = "snowglobe-rebuild";
  };
}
