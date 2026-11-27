{
  flake,
  pkgs,
  lib,
  ...
}:
{
  imports = [ flake.outputs.nixosModules.live-cd ];
  hardware = {
    # To get drivers for various wireless devices
    enableAllFirmware = lib.mkDefault true;
  };

  users.defaultUserShell = pkgs.zsh;

  # zsh will complain about no config file in the home directory
  system = {
    userActivationScripts = {
      create-zshrc = ''
        if [ ! -e "$HOME/.zshrc" ]; then
          printf "#" >"$HOME/.zshrc"
        fi
      '';
    };
  };
}
