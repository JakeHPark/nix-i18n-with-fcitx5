{
  pkgs,
  home-manager,
  nixosSystem,
  nixosModule,
  homeManagerModule,
}:

let
  inherit (pkgs) lib;

  systemConfig =
    {
      selector ? null,
      shortcut ? null,
      plasma ? true,
      wayland ? null,
    }:
    (nixosSystem {
      system = pkgs.stdenv.hostPlatform.system;
      modules = [
        nixosModule
        {
          system.stateVersion = "26.11";
          services.desktopManager.plasma6.enable = plasma;
          i18nWithFcitx5 = {
            enable = true;
            inherit wayland;
            keyboardLayouts = [
              "us-intl"
              "hangul"
            ];
            enable24HourTime = true;
            settings.globalOptions.Behavior.DefaultPageSize = 8;
          }
          // lib.optionalAttrs (selector != null) { emojiSelector = selector; }
          // lib.optionalAttrs (shortcut != null) { emojiSelectorShortcut = shortcut; };
        }
      ];
    }).config;

  homeConfig =
    osConfig:
    (home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs = { inherit osConfig; };
      modules = [
        homeManagerModule
        {
          home.username = "fixture";
          home.homeDirectory = "/home/fixture";
          home.stateVersion = "26.11";
          xdg.configHome = "/home/fixture/custom config";
          i18nWithFcitx5 = {
            enable = true;
            emojiSelectorConfig = {
              im-emoji-picker.General.closeAfterFirstInput = true;
              emojilla.general.columns = 10;
            };
          };
        }
      ];
    }).config;

  default = systemConfig { };
  enabled = systemConfig { selector = true; };
  emojilla = systemConfig {
    selector = "emojilla";
    shortcut = "Ctrl+Alt+;";
  };
  quickPhrase = systemConfig {
    selector = "quick-phrase";
    shortcut = "Ctrl+Alt+;";
  };
  disabled = systemConfig { selector = false; };
  nonPlasma = systemConfig { plasma = false; };
  plasmaX11 = systemConfig { wayland = false; };

  defaultHome = homeConfig default;
  enabledHome = homeConfig enabled;
  emojillaHome = homeConfig emojilla;
  quickPhraseHome = homeConfig quickPhrase;
  disabledHome = homeConfig disabled;
  nonPlasmaHome = homeConfig nonPlasma;
  plasmaX11Home = homeConfig plasmaX11;

  fcitx = config: config.i18n.inputMethod.fcitx5;
  addons = config: map lib.getName (fcitx config).addons;
  trigger = config: addon: (fcitx config).settings.addons.${addon}.sections.TriggerKey."0";
  stockShortcut =
    config: config.programs.plasma.shortcuts."services/org.kde.plasma.emojier.desktop"._launch or null;

  pickerEntries =
    config:
    lib.intersectLists [ "im-emoji-picker-settings" "emojilla-settings" ] (
      builtins.attrNames config.home.activation
    );

  failures = lib.runTests {
    testLayouts = {
      expr = (fcitx default).settings.inputMethod;
      expected = {
        GroupOrder."0" = "Default";
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us-intl";
          DefaultIM = "keyboard-us-intl";
        };
        "Groups/0/Items/0".Name = "keyboard-us-intl";
        "Groups/0/Items/1".Name = "hangul";
      };
    };

    testInferredAddonAndOverrides = {
      expr = [
        (builtins.elem "fcitx5-hangul" (addons default))
        default.i18n.extraLocaleSettings.LC_TIME
        (fcitx default).settings.globalOptions.Behavior.DefaultPageSize
      ];
      expected = [
        true
        "C.UTF-8"
        8
      ];
    };

    testDefaultAndBooleanAlias = {
      expr = [
        default.i18nWithFcitx5.emojiSelector
        (builtins.elem "im-emoji-picker" (addons default))
        (addons enabled == addons default)
        (trigger default "im-emoji-picker")
        (pickerEntries defaultHome)
        (pickerEntries enabledHome)
      ];
      expected = [
        "im-emoji-picker"
        true
        true
        "Super+period"
        [ "im-emoji-picker-settings" ]
        [ "im-emoji-picker-settings" ]
      ];
    };

    testEmojillaShortcut = {
      expr = [
        (builtins.elem "emojilla-fcitx5" (addons emojilla))
        emojilla.systemd.user.services.emojilla.environment.EMOJILLA_X11_TRIGGER
        emojillaHome.programs.plasma.shortcuts."services/emojilla-toggle.desktop"._launch
        (pickerEntries emojillaHome)
      ];
      expected = [
        true
        "Control+Alt+semicolon"
        "Ctrl+Alt+;"
        [ "emojilla-settings" ]
      ];
    };

    testQuickPhrase = {
      expr = [
        (trigger quickPhrase "quickphrase")
        (fcitx quickPhrase).settings.globalOptions."Behavior/EnabledAddons"
        (pickerEntries quickPhraseHome)
      ];
      expected = [
        "Control+Alt+semicolon"
        {
          "0" = "emoji";
          "1" = "quickphrase";
        }
        [ ]
      ];
    };

    testPlasmaIntegration = {
      expr = [
        defaultHome.programs.plasma.configFile.kwinrc.Wayland.InputMethod.value
        (map (rule: rule.apply.acceptfocus.value) defaultHome.programs.plasma.window-rules)
        (stockShortcut defaultHome)
        (stockShortcut emojillaHome)
        (stockShortcut quickPhraseHome)
        (stockShortcut disabledHome)
      ];
      expected = [
        "/run/current-system/sw/share/applications/fcitx5-wayland-launcher.desktop"
        [ false ]
        [ ]
        [ ]
        [ ]
        null
      ];
    };

    testPlasmaWithWaylandDisabled = {
      expr = [
        (fcitx plasmaX11).waylandFrontend
        plasmaX11Home.programs.plasma.enable
        (lib.hasAttrByPath [ "kwinrc" "Wayland" "InputMethod" ] plasmaX11Home.programs.plasma.configFile)
        (stockShortcut plasmaX11Home)
        (pickerEntries plasmaX11Home)
      ];
      expected = [
        false
        true
        false
        [ ]
        [ "im-emoji-picker-settings" ]
      ];
    };

    testDisabledAndNonPlasma = {
      expr = [
        (builtins.elem "im-emoji-picker" (addons disabled))
        (pickerEntries disabledHome)
        (fcitx nonPlasma).waylandFrontend
        nonPlasmaHome.programs.plasma.enable
        (pickerEntries nonPlasmaHome)
      ];
      expected = [
        false
        [ ]
        false
        false
        [ "im-emoji-picker-settings" ]
      ];
    };
  };

  activationScript =
    name: config:
    pkgs.writeShellScript name ''
      set -euo pipefail
      ${config.home.activation.${name}.data}
    '';
in
assert lib.assertMsg (failures == [ ]) ("Configuration tests failed: " + builtins.toJSON failures);
pkgs.runCommand "fcitx5-configuration-tests" { } ''
  bash ${./activation.sh} \
    ${activationScript "im-emoji-picker-settings" nonPlasmaHome} \
    ${activationScript "emojilla-settings" emojillaHome}
  touch "$out"
''
