{
  nixpkgs-stable,
  final,
  prev,
}:
let
  lib = prev.lib;
in
{
  # freetube = prev.freetube.overrideAttrs (old: rec {
  #   version = "0.26.1";
  #   src = prev.fetchFromGitHub {
  #     owner = "FreeTubeApp";
  #     repo = "Freetube";
  #     tag = "v0.26.1-beta";
  #     hash = "sha256-usQGw3BSiAhzUpFgew+bo50K2s4bSCJk0CvwLXnae20=";
  #   };
  #
  #   pnpmDeps = prev.fetchPnpmDeps {
  #     inherit (old) pname;
  #     inherit version src;
  #     pnpm = prev.pnpm_11;
  #     fetcherVersion = 4;
  #     hash = "sha256-7cxg384UNK7hIGlwxwxXpn6z8nERmb62Wb9j7MsOfbE";
  #   };
  # });

  ani-cli = prev.ani-cli.overrideAttrs (
    old:
    let
      version = "5.2";
    in
    {
      inherit version;
      src = prev.fetchFromGitHub {
        owner = "pystardust";
        repo = "ani-cli";
        tag = "v${version}";
        hash = "sha256-itJRdhZpB1iaisDnU6kCAwLvKiwGZH05+ik292HS4LU=";
      };
    }
  );

  # pykeepass fails a check and prevents qutebrowser from building.
  qutebrowser =
    let
      pykeepass = prev.python3Packages.pykeepass.overrideAttrs (old: {
        doInstallCheck = false;
      });
    in
    prev.qutebrowser.overridePythonAttrs (old: {
      dependencies = (lib.remove prev.python3.pkgs.pykeepass old.dependencies) ++ [ pykeepass ];
    });

  # puddletag's icon is installed to the incorrect location
  # This causes some programs to display an empty icon entry
  puddletag = prev.puddletag.overridePythonAttrs (old: {
    # 12-25-2026 - puddletag fails with missing module "packaging"
    dependencies = old.dependencies ++ [ prev.python3.pkgs.packaging ];
  });

  lazygit = prev.lazygit.overrideAttrs (old: {
    version = "0.69.0";
    src = prev.fetchFromGitHub {
      owner = "jesseduffield";
      repo = "lazygit";
      tag = "v0.69.0";
      hash = "sha256-/Q3rI0vrPCjG4s8tEGkwrOjGQ/816LqpPdVGRKhTEV8=";
    };
  });

  # fix the symlinks in zsh-syntax-highlighting
  zsh-syntax-highlighting = prev.zsh-syntax-highlighting.overrideAttrs {
    installPhase = ''
      PLUGIN_DIR="$out/share/zsh/plugins/zsh-syntax-highlighting"
      mkdir -p "$PLUGIN_DIR/highlighters"
      cp -r ./highlighters/* "$PLUGIN_DIR/highlighters"
      for link in $(find "$PLUGIN_DIR" -type l); do
        rm "$link"
      done

      install -D zsh-syntax-highlighting.plugin.zsh \
        "$PLUGIN_DIR/zsh-syntax-highlighting.plugin.zsh"
      install -D zsh-syntax-highlighting.zsh \
        "$PLUGIN_DIR/zsh-syntax-highlighting.zsh"
      install -D .revision-hash \
        "$PLUGIN_DIR/.revision-hash"
      install -D .version \
        "$PLUGIN_DIR/.version"

      ln -s "$PLUGIN_DIR" $out/share/zsh-syntax-highlighting
    '';
  };

  # give btop cuda and rocm support
  btop = prev.btop.override {
    rocmSupport = true;
    cudaSupport = true;
  };
}
