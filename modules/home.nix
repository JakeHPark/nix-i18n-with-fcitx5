{
  emojiPicker,
  patchIni,
  patchToml,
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
  shortcut = attrByPath [ "i18nWithFcitx5" "emojiSelectorShortcut" ] "Super+." osConfig;
  plasmaShortcut = (import ../lib/emoji-shortcut.nix lib shortcut).plasma;
  pickerEnabled = enabledAtOs [ "i18nWithFcitx5" "enable" ] && selector != false;
  waylandFrontend = enabledAtOs [ "i18n" "inputMethod" "fcitx5" "waylandFrontend" ];
  configurePicker = pickerEnabled && waylandFrontend;
  selectEmojilla = selector == "emojilla";
  selectImEmojiPicker = selector == "im-emoji-picker" || selector == true;
  useEmojilla = configurePicker && selectEmojilla;
  useImEmojiPicker = configurePicker && selectImEmojiPicker;
  pickerConfig = cfg.emojiSelectorConfig;
in
{
  imports = [ plasmaModule ];

  options.i18nWithFcitx5 = {
    enable = mkEnableOption "declarative Fcitx5 Home Manager defaults";

    emojiSelectorConfig = {
      im-emoji-picker = mkOption {
        type = types.attrsOf (types.attrsOf (types.nullOr (types.oneOf [
          types.bool
          types.int
          types.float
          types.str
        ])));
        default = { };
        description = "Qt INI sections and scalar settings for im-emoji-picker. Null removes a setting.";
      };

      emojilla = mkOption {
        type = types.attrsOf (pkgs.formats.json { }).type;
        default = { };
        description = "TOML settings for Emojilla. Null removes a key or table.";
      };
    };

    waylandLauncher = mkOption {
      type = types.str;
      default = "/run/current-system/sw/share/applications/fcitx5-wayland-launcher.desktop";
      description = "Desktop file path to set as Plasma's Wayland input method.";
    };
  };

  config = lib.mkMerge [
    (mkIf (cfg.enable && pickerEnabled) {
      home.activation.im-emoji-picker-settings = mkIf (selectImEmojiPicker && pickerConfig.im-emoji-picker != { }) (
        patchIni {
          inherit lib pkgs;
          path = "${config.xdg.configHome}/gazatu.xyz/im-emoji-picker.ini";
          options = pickerConfig.im-emoji-picker;
          format = "qsettings";
        }
      );

      home.activation.emojilla-settings = mkIf (selectEmojilla && pickerConfig.emojilla != { }) (
        patchToml {
          inherit lib pkgs;
          path = "${config.xdg.configHome}/emojilla/config.toml";
          options = pickerConfig.emojilla;
        }
      );
    })

    (mkIf (cfg.enable && detectedPlasma) {
      xdg.desktopEntries.emojilla-toggle = mkIf useEmojilla {
        name = "Toggle Emojilla";
        exec = "${emojiPicker pkgs}/bin/emojilla toggle";
        icon = "emojilla";
        noDisplay = true;
        settings.X-KDE-GlobalAccel-CommandShortcut = "true";
      };

      programs.plasma = {
        enable = mkDefault true;
        configFile = mkIf waylandFrontend {
          kwinrc.Wayland.InputMethod = mkDefault cfg.waylandLauncher;
        };

        shortcuts = mkIf pickerEnabled (
          { "services/org.kde.plasma.emojier.desktop"._launch = mkDefault [ ]; }
          // lib.optionalAttrs configurePicker {
            "services/emojilla-toggle.desktop"._launch = mkDefault (if useEmojilla then plasmaShortcut else [ ]);
          }
        );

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
    })
  ];
}
