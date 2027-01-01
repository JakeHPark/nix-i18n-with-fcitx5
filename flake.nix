{
  description = "Convenient declarative Fcitx5 i18n defaults for NixOS and Plasma";

  inputs = {
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.home-manager.follows = "home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    im-emoji-picker = {
      url = "github:GaZaTu/im-emoji-picker";
      flake = false;
    };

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
      home-manager,
      im-emoji-picker,
      plasma-manager,
      nixpkgs,
      nix-home-utils,
      ...
    }:
    let
      emojiPicker =
        pkgs:
        emojilla.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
          # Allow the systemd user service to set the X11 hotkey while retaining the user's TOML.
          postPatch = (old.postPatch or "") + ''
            substituteInPlace crates/emojilla-ui/src/daemon.rs --replace-fail \
              '    let (mut config, diagnostic) = emojilla_core::config::load();' \
              '    let (mut config, diagnostic) = emojilla_core::config::load();
                if let Ok(trigger) = std::env::var("EMOJILLA_X11_TRIGGER") {
                    config.x11.trigger = trigger;
                }'
          '';
        });
      emojiAddon = pkgs: pkgs.callPackage ./pkgs/emojilla-fcitx5.nix {
        src = emojilla.outPath;
        inherit (emojiPicker pkgs) version;
      };

      imEmojiPicker = pkgs: pkgs.callPackage ./pkgs/im-emoji-picker.nix {
        src = im-emoji-picker.outPath;
        inherit (pkgs.qt5) qtbase qtwayland;
      };

      nixosModule = import ./modules/fcitx5-i18n.nix {
        inherit emojiPicker emojiAddon imEmojiPicker;
      };
      homeManagerModule = import ./modules/home.nix {
        inherit emojiPicker;
        inherit (import "${nix-home-utils}/lib" { inherit (nixpkgs) lib; }) patchIni patchToml;
        plasmaModule =
          plasma-manager.homeModules.plasma-manager or plasma-manager.homeManagerModules.plasma-manager;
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
          im-emoji-picker = imEmojiPicker pkgs;
          configuration = import ./tests {
            inherit pkgs home-manager nixosModule homeManagerModule;
            inherit (nixpkgs.lib) nixosSystem;
          };
        }
      );

      nixosModules.default = nixosModule;
      nixosModules.fcitx5-i18n = nixosModule;

      homeManagerModules.default = homeManagerModule;
      homeManagerModules.fcitx5-i18n = homeManagerModule;
    };
}
