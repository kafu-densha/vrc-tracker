{
  description = "VRC Tracker";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
    flake-utils.url = "github:numtide/flake-utils";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      treefmt-nix,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
            android_sdk.accept_license = true;
          };
        };

        treefmtConfig = treefmt-nix.lib.evalModule pkgs {
          projectRootFile = "flake.nix";

          programs.nixfmt.enable = true;
          programs.deadnix.enable = true;
          programs.statix.enable = true;
          programs.dart-format.enable = true;
        };
      in
      {
        formatter = treefmtConfig.config.build.wrapper;
        checks.formatting = treefmtConfig.config.build.check self;

        devShells.default = pkgs.mkShellNoCC (
          let
            androidComposition = pkgs.androidenv.composeAndroidPackages {
              includeNDK = true;
              platformVersions = [
                "34"
                "35"
                "36"
                "37"
              ];
              cmakeVersions = [
                "latest"
                "3.22.1"
              ];
              buildToolsVersions = [
                "latest"
                "36.0.0"
              ];
              ndkVersions = [
                "30.0.16248370"
                "28.2.13676358"
              ];
              includeEmulator = true;
              includeSystemImages = true;
              systemImageTypes = [ "google_apis_playstore" ];
              extraLicenses = [
                "android-googletv-license"
                "android-sdk-arm-dbt-license"
                "android-sdk-license"
                "android-sdk-preview-license"
                "google-gdk-license"
                "intel-android-extra-license"
                "intel-android-sysimage-license"
                "mips-android-sysimage-license"
                "android-googlexr-license"
                "microxr-sysimage-license"
              ];
            };
            androidSdk = androidComposition.androidsdk;
          in
          {
            shellHook = ''
              export PATH=$PATH:${androidSdk}/libexec/android-sdk/platform-tools
              export PATH=$PATH:${androidSdk}/libexec/android-sdk/cmdline-tools/latest/bin
              export PATH=$PATH:${androidSdk}/libexec/android-sdk/emulator
              export PATH="$PATH":"$HOME/.pub-cache/bin"
            '';
            nativeBuildInputs = [ treefmtConfig.config.build.wrapper ];

            ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
            ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
            JAVA_HOME = "${pkgs.jdk}";
            GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidSdk}/libexec/android-sdk/build-tools/34.0.0/aapt2";

            packages =
              with pkgs;
              [
                flutter
                androidSdk
                jdk
                firebase-tools
                wrangler
              ]
              ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [
                mesa-demos
                libGL
                vulkan-loader
                qemu_kvm
              ];

            LD_LIBRARY_PATH = pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux (
              pkgs.lib.makeLibraryPath [
                pkgs.libGL
                pkgs.vulkan-loader
              ]
            );
          }
        );
      }
    );
}
