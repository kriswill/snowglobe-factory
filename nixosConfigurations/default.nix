{ flake }:
let
  inputs = flake.inputs;
  outputs = flake.outputs;
  lib = inputs.nixpkgs.lib;
  slib = outputs.lib;
in
{
  snowglobe-installer-x86_64 = slib.mkNixosHost {
    hostname = "nixos-installer";
    system = "x86_64-linux";
    configDir = ./snowglobe-installer;
    specialArgs = { inherit flake; };
  };

  snowglobe-installer-x86_64-with-cache = slib.mkNixosHost {
    hostname = "nixos-installer";
    system = "x86_64-linux";
    configDir = ./snowglobe-installer;
    specialArgs = { inherit flake; };
    modules = [
      {
        snowglobe-factory.enableCache = true;
        environment.sessionVariables.SNOWGLOBE_FACTORY_TRUST_CACHE = "1";
      }
    ];
  };

  snowglobe-installer-x86_64-small = slib.mkNixosHost {
    hostname = "nixos-installer";
    system = "x86_64-linux";
    configDir = ./snowglobe-installer;
    specialArgs = { inherit flake; };
    modules = [
      {
        hardware = {
          enableRedistributableFirmware = lib.mkForce false;
          enableAllFirmware = lib.mkForce false;
        };
      }
    ];
  };

  snowglobe-installer-x86_64-small-with-cache = slib.mkNixosHost {
    hostname = "nixos-installer";
    system = "x86_64-linux";
    configDir = ./snowglobe-installer;
    specialArgs = { inherit flake; };
    modules = [
      {
        environment.sessionVariables.SNOWGLOBE_FACTORY_TRUST_CACHE = "1";
        snowglobe-factory.enableCache = true;
        hardware = {
          enableRedistributableFirmware = lib.mkForce false;
          enableAllFirmware = lib.mkForce false;
        };
      }
    ];
  };

  testmonkey-default = slib.mkNixosHost {
    hostname = "testmonkey";
    system = "x86_64-linux";
    configDir = ./testmonkeys/testmonkey-default;
    specialArgs = { inherit flake; };
  };

  testmonkey-xfce = slib.mkNixosHost {
    hostname = "testmonkey-xfce";
    system = "x86_64-linux";
    configDir = ./testmonkeys/testmonkey-xfce;
    specialArgs = { inherit flake; };
  };

  testmonkey-kde = slib.mkNixosHost {
    hostname = "testmonkey-kde";
    system = "x86_64-linux";
    configDir = ./testmonkeys/testmonkey-kde;
    specialArgs = { inherit flake; };
  };

  testmonkey-cinnamon = slib.mkNixosHost {
    hostname = "testmonkey-cinnamon";
    system = "x86_64-linux";
    configDir = ./testmonkeys/testmonkey-cinnamon;
    specialArgs = { inherit flake; };
  };
}
