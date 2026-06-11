{
  description = "Helium Browser Binary";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = {
    self,
    nixpkgs,
    flake-utils,
  }:
    flake-utils.lib.eachSystem ["x86_64-linux" "aarch64-linux"] (system: let
      pkgs = import nixpkgs {inherit system;};
      archSuffix =
        {
          x86_64-linux = "x86_64_linux";
          aarch64-linux = "arm64_linux";
        }.${
          system
        } or (throw "unsupported system: ${system}");

      pname = "helium";
      version = "0.13.2.1";
    in {
      packages.default = pkgs.stdenv.mkDerivation {
        inherit pname version;

        src = pkgs.fetchurl {
          url = "https://github.com/imputnet/helium-linux/releases/download/${version}/${pname}-${version}-${archSuffix}.tar.xz";
          sha256 =
            if system == "x86_64-linux"
            then "3b21c86dd118041c8568435ad160fb5a853380baf211a4f8eeef05913ece63e7"
            else "397450a452f7ac657ed24a19e199988a862e088c40dbf72e3a0ecfe3c1a65a52";
        };

        nativeBuildInputs = with pkgs; [
          autoPatchelfHook
          makeWrapper
        ];

        buildInputs = with pkgs; [
          alsa-lib
          at-spi2-core
          cairo
          nspr
          nss
          pango
          qt6.qtbase
          stdenv.cc.cc.lib
          systemd
          libx11
          libxcomposite
          libxdamage
          libxext
          libxfixes
          libxrandr
          libxcb
        ];

        dontBuild = true;
        dontConfigure = true;
        dontWrapQtApps = true;

        patches = [./nix-wrapper.patch];

        installPhase = ''
          runHook preInstall
          mkdir -p $out/opt/${pname} $out/bin

          # No need for Qt5 shim since we link against Qt6 directly
          rm -f libqt5_shim.so

          if [ -f "product_logo_256.png" ]; then
            mkdir -p $out/share/icons/hicolor/256x256/apps
            cp product_logo_256.png $out/share/icons/hicolor/256x256/apps/helium-browser.png
          fi

          if [ -f "helium.desktop" ]; then
            substituteInPlace helium.desktop \
              --replace-fail "Name=Helium" "Name=Helium Browser" \
              --replace-fail "Exec=helium" "Exec=helium-browser" \
              --replace-fail "Icon=helium" "Icon=helium-browser"

            mkdir -p $out/share/applications
            cp helium.desktop $out/share/applications/helium-browser.desktop
          fi

          cp -r * $out/opt/${pname}/
          ln -s $out/opt/${pname}/helium-wrapper $out/bin/helium-browser
          runHook postInstall
        '';

        meta = with pkgs.lib; {
          mainProgram = "helium-browser";
          description = "Chromium-based web browser with a focus on privacy";
          homepage = "https://helium.computer";
          license = with licenses; [gpl3Only bsd3];
          platforms = ["x86_64-linux" "aarch64-linux"];
          sourceProvenance = with sourceTypes; [binaryNativeCode];
        };
      };

      apps.default = flake-utils.lib.mkApp {
        drv = self.packages.${system}.default;
        exePath = "/bin/helium-browser";
      };

      formatter = pkgs.alejandra;
    })
    // {
      overlays.default = final: prev: {
        helium = self.packages.${prev.system}.default;
      };
    };
}
