{ flake }:
{
  # wrapper for lib.nixosSystem
  mkNixosHost = import ./mkNixosHost.nix { inherit flake; };
  mkNixosInstaller = import ./mkNixosInstaller.nix { inherit flake; };
}
