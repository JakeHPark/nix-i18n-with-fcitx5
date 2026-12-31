{
  emojiPicker,
  plasmaModule,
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

  detectedPlasma6 = enabledAtOs [ "services" "desktopManager" "plasma6" "enable" ];
  # Newer NixOS versions throw when the removed Plasma 5 option is read.
  legacyPlasma = builtins.tryEval (
    enabledAtOs [ "services" "xserver" "desktopManager" "plasma5" "enable" ]
  );
  detectedPlasma = detectedPlasma6 || (legacyPlasma.success && legacyPlasma.value);

  selector = attrByPath [ "i18nWithFcitx5" "emojiSelector" ] false osConfig;
  configurePicker =
    enabledAtOs [ "i18nWithFcitx5" "enable" ]
    && enabledAtOs [ "i18n" "inputMethod" "fcitx5" "waylandFrontend" ]
    && selector != false;
  useEmojilla = configurePicker && (selector == true || selector == "emojilla");
  useImEmojiPicker = configurePicker && selector == "im-emoji-picker";
in
{
  imports = [ plasmaModule ];

  options.i18nWithFcitx5 = {
    enable = mkEnableOption "declarative Fcitx5 Home Manager defaults";

    waylandLauncher = mkOption {
      type = types.str;
      default =
        if useEmojilla || useImEmojiPicker then
          "/run/current-system/sw/share/applications/org.fcitx.Fcitx5.desktop"
        else
          "/run/current-system/sw/share/applications/fcitx5-wayland-launcher.desktop";
      description = "Desktop file path to set as Plasma's Wayland input method.";
    };
  };

  config = mkIf (cfg.enable && detectedPlasma) {
    xdg.desktopEntries.emojilla-toggle = mkIf useEmojilla {
      name = "Toggle Emojilla";
      exec = "${emojiPicker pkgs}/bin/emojilla toggle";
      icon = "emojilla";
      noDisplay = true;
      settings.X-KDE-GlobalAccel-CommandShortcut = "true";
    };

    programs.plasma = {
      enable = mkDefault true;
      configFile.kwinrc.Wayland.InputMethod = mkDefault cfg.waylandLauncher;

      shortcuts = mkIf configurePicker {
        "services/emojilla-toggle.desktop"._launch = mkDefault (if useEmojilla then "Meta+." else [ ]);
        "services/org.kde.plasma.emojier.desktop"._launch = mkDefault [ ];
      };

      window-rules = mkIf useImEmojiPicker [
        {
          description = "im-emoji-picker";
          match.title = "im-emoji-picker";
          apply = {
            acceptfocus = {
              value = false;
              apply = "force";
            };
            # KWin's PopupLayer stays above the active app, including fullscreen.
            layer = mkIf detectedPlasma6 {
              value = 6;
              apply = "force";
            };
          };
        }
      ];
    };
  };
}
