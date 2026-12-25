{
  flake,

  lib,
  writeShellApplication,
  gitMinimal,
  fzf,
  nvd,
  nix-output-monitor,
}:
writeShellApplication {
  name = "snowglobe-rebuild";
  bashOptions = [ ];
  checkPhase = "";
  text = lib.replaceString "#!/bin/sh" "" (
    builtins.readFile (flake + "/lib/scripts/snowglobe-rebuild.sh")
  );
  runtimeInputs = [
    gitMinimal
    fzf
    nix-output-monitor
    nvd
  ];

  meta = {
    description = "Alternative to nixos-rebuild that integrates git, nix-output-monitor, and nvd";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.EarthGman ];
    mainProgram = "snowglobe-rebuild";
  };

  derivationArgs = rec {
    pname = "snowglobe-rebuild";
    name = "${pname}-${version}";
    version = "1.0";
  };
}
