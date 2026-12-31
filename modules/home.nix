{
  emojiPicker,
  nix-home-utils,
}:

{
  config,
  lib,
  osConfig ? { },
  pkgs,
  ...
}:

let
  inherit (lib)
    attrByPath
    mkDefault
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  cfg = config.i18nWithFcitx5;

  enabledAtOs = path: attrByPath path false osConfig == true;

  detectedPlasma =
    enabledAtOs [
      "services"
      "desktopManager"
      "plasma6"
      "enable"
    ]
    || enabledAtOs [
      "services"
      "xserver"
      "desktopManager"
      "plasma5"
      "enable"
    ];

  useEmojillaShortcut =
    enabledAtOs [ "i18nWithFcitx5" "enable" ]
    && enabledAtOs [ "i18nWithFcitx5" "emojiSelector" ]
    && enabledAtOs [ "i18n" "inputMethod" "fcitx5" "waylandFrontend" ];

in
{
  options.i18nWithFcitx5 = {
    enable = mkEnableOption "declarative Fcitx5 Home Manager defaults";

    waylandLauncher = mkOption {
      type = types.str;
      default =
        if useEmojillaShortcut then
          "/run/current-system/sw/share/applications/org.fcitx.Fcitx5.desktop"
        else
          "/run/current-system/sw/share/applications/fcitx5-wayland-launcher.desktop";
      description = "Desktop file path to set as Plasma's Wayland input method.";
    };
  };

  config = mkIf (cfg.enable && detectedPlasma) {
    xdg.desktopEntries.emojilla-toggle = mkIf useEmojillaShortcut {
      name = "Toggle Emojilla";
      exec = "${emojiPicker pkgs}/bin/emojilla toggle";
      icon = "emojilla";
      noDisplay = true;
      settings.X-KDE-GlobalAccel-CommandShortcut = "true";
    };

    home.activation.emojilla-shortcut = mkIf useEmojillaShortcut (
      nix-home-utils.lib.mkPatchIniActivation {
        inherit lib pkgs;
        path = "${config.xdg.configHome}/kglobalshortcutsrc";
        options.services = {
          "emojilla-toggle.desktop"._launch = "Meta+.";
          "org.kde.plasma.emojier.desktop"._launch = "none";
        };
      }
    );

    home.activation.fcitx5-i18n-kwin = mkDefault (
      nix-home-utils.lib.mkPatchIniActivation {
        inherit lib pkgs;
        path = ".config/kwinrc";
        options.Wayland.InputMethod = cfg.waylandLauncher;
      }
    );
  };
}
