# build a live installation media of a specified configuration with full offline support.

{ flake, ... }:
let
  sfOutputs = flake.outputs;
in
{
  nixosConfiguration ? null,
  flake,

  # whether to include the entire toplevel build closure
  # This will allow rebuilding changes to the system's runtime closure while offline, but will also require hundreds of gigabytes of nix build dependencies.
  bakeBuildClosure ? false,

  # extra configuration you wish to bake into your installer
  extraModules ? [ ],
}:
let
  pkgs = nixosConfiguration.pkgs;
  lib = nixosConfiguration.lib;
  systemBuild = nixosConfiguration.config.system.build;
  flakeLock =
    if builtins.pathExists "${flake}/flake.lock" then
      builtins.fromJSON (builtins.readFile "${flake}/flake.lock")
    else
      throw "mkNixosInstaller: no flake.lock found. Did you forget to pass your flake to the function?";

  isRelativePath =
    node: (node.locked.type or "") == "path" && !(lib.hasPrefix "/" (node.locked.path or "/"));

  pin =
    _name: node:
    if node ? locked && !isRelativePath node then
      let
        fetched = fetchTree (removeAttrs node.locked [ "lastModified" ]);
      in
      {
        value = node // {
          locked = {
            type = "path";
            path = fetched.outPath;
            narHash = fetched.narHash;
          }
          // (if node.locked ? lastModified then { inherit (node.locked) lastModified; } else { })
          // (if node.locked ? rev then { inherit (node.locked) rev; } else { })
          // (if node.locked ? revCount then { inherit (node.locked) revCount; } else { });
        };
        source = fetched.outPath;
      }
    else
      {
        value = node;
        source = null;
      };

  pinnedNodes = builtins.mapAttrs pin flakeLock.nodes;

  inputSources = builtins.filter (path: path != null) (
    map (entry: entry.source) (builtins.attrValues pinnedNodes)
  );

  sopsStoreContents =
    if systemBuild ? sops-nix-manifest then
      builtins.attrValues {
        inherit (systemBuild)
          sops-nix-manifest
          sops-nix-users-manifest
          ;
      }
    else
      [ ];

  diskoStoreContents =
    if systemBuild ? diskoScript then
      [
        systemBuild.diskoScript
      ]
    else
      [ ];

  # full closures to bake into the installer
  closureDependencies = [
    # runtime closures
    pkgs.perlPackages.ConfigIniFiles
    pkgs.perlPackages.FileSlurp
    systemBuild.toplevel

    # build closures
    pkgs.stdenv.drvPath # required for disko to work offline for some reason
  ]
  ++ lib.optional bakeBuildClosure systemBuild.toplevel.drvPath
  ++ diskoStoreContents
  ++ sopsStoreContents;

  closureStoreContents = lib.singleton (pkgs.closureInfo { rootPaths = closureDependencies; });

  storeContents = closureStoreContents ++ inputSources ++ diskoStoreContents ++ sopsStoreContents;

  modules =
    lib.singleton (sfOutputs.nixosModules.live-cd)
    ++ (lib.singleton {
      nix = {
        # wipe the flake registry for compatibility with offline mode.
        settings.flake-registry = "";
      };
      # deploy a writeable copy of your configuration flake to the ISO.
      systemd.services.deploy-fleet-config = {
        description = "your fleet's flake deployment";
        wantedBy = [ "multi-user.target" ];
        unitConfig = {
          RequiresMountsFor = "/iso";
          ConditionPathExists = [
            "/iso/fleet"
            "!/etc/snowglobe-factory/fleet"
          ];
        };
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          mkdir -p /etc/snowglobe-factory
          cp -rT /iso/fleet /etc/snowglobe-factory/fleet
          chmod -R u+w /etc/snowglobe-factory/fleet
        '';
      };

      isoImage = {
        inherit storeContents;
        contents = [
          {
            source = flake;
            target = "/fleet";
          }
        ];
      };
    })
    ++ extraModules;
in
if nixosConfiguration != null then
  nixosConfiguration.extendModules { inherit modules; }
else
  throw ''
    mkNixosInstaller: no configuration provided
  ''
