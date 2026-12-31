{
  description = "Convenient declarative Fcitx5 i18n defaults for NixOS and Plasma";

  inputs = {
    nix-home-utils = {
      url = "github:JakeHPark/nix-home-utils";
      flake = false;
    };

    emojilla = {
      url = "gitlab:artemp841/emojilla";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      emojilla,
      nix-home-utils,
      nixpkgs,
      ...
    }:
    let
      nixHomeUtils = {
        lib = import "${nix-home-utils}/lib" {
          inherit (nixpkgs) lib;
        };
      };

      emojiPicker = pkgs: emojilla.packages.${pkgs.stdenv.hostPlatform.system}.default;
      emojiAddon = pkgs: pkgs.callPackage ./pkgs/emojilla-fcitx5.nix {
        src = emojilla.outPath;
        inherit (emojiPicker pkgs) version;
      };

      nixosModule = import ./modules/fcitx5-i18n.nix {
        inherit emojiPicker emojiAddon;
      };
      homeManagerModule = import ./modules/home.nix {
        inherit emojiPicker;
        nix-home-utils = nixHomeUtils;
      };
    in
    {
      checks = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          emojilla = emojiPicker pkgs;
          emojilla-fcitx5 = emojiAddon pkgs;
        }
      );

      nixosModules.default = nixosModule;
      nixosModules.fcitx5-i18n = nixosModule;

      homeManagerModules.default = homeManagerModule;
      homeManagerModules.fcitx5-i18n = homeManagerModule;
    };
}
