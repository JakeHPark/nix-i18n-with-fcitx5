# Nix i18n with Fcitx5

Declarative Fcitx5 setup for NixOS, with optional Home Manager integration
for Plasma Wayland. I use it to switch between English, French, and Korean
with `Super+Space` (called `Meta+Space` on Plasma). It uses
[`im-emoji-picker`](https://github.com/GaZaTu/im-emoji-picker) by default for
emoji selection and exposes an option for 24-hour time. This
flake saves you the hassle of removing duplicate startup entries, setting
the default input method, and all sorts of other arcane fixes.

## Install on NixOS

Add the flake input and include its NixOS module in your host configuration.

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  inputs.nix-i18n-with-fcitx5 = {
    url = "github:JakeHPark/nix-i18n-with-fcitx5";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, nix-i18n-with-fcitx5, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        nix-i18n-with-fcitx5.nixosModules.default
      ];
    };
  };
}
```

The default layouts are US English and US International. Use `Super+Space`
to cycle forward and `Shift+Super+Space` to cycle backward. Use `Super+.` to
pick emojis. After configuring, remember to sign out and back in.

### Plasma integration

If you already have Home Manager and [Plasma Manager](https://github.com/nix-community/plasma-manager),
make sure the flake follows the same input to prevent potential conflicts:

```nix
inputs.nix-i18n-with-fcitx5 = {
  url = "github:JakeHPark/nix-i18n-with-fcitx5";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.plasma-manager.follows = "plasma-manager";
};
```

And register the Home Manager module:

```nix
{
  home-manager.sharedModules = [
    nix-i18n-with-fcitx5.homeManagerModules.default
  ];
}
```

And in your Home Manager configuration:

```nix
i18nWithFcitx5.enable = true;
```

When Plasma is enabled in NixOS, the Home Manager module configures the
selected emoji picker’s shortcut and window rules where applicable through
Plasma Manager. It sets KWin’s Wayland input method when the Fcitx5
Wayland frontend is enabled. Log out and back in after rebuilding to load
the new addon and settings.
Use the Home Manager option `i18nWithFcitx5.waylandLauncher` to override
the input method’s desktop file.

## Choose layouts and input methods

Add this to your NixOS configuration for US English, US International, Korean,
and 24-hour time.

```nix
{
  i18n.defaultLocale = "en_AU.UTF-8";

  i18nWithFcitx5 = {
    enable = true;
    enable24HourTime = true;
    keyboardLayouts = [ "us" "us-intl" "hangul" ];
  };
}
```

The first entry is the starting input method. XKB layouts and variants such
as `us`, `us-intl`, and `fr-oss` become Fcitx keyboard input methods. Fcitx uses
the first XKB entry as the underlying keyboard layout. If the list contains
only input methods such as `hangul`, it uses
`i18nWithFcitx5.defaultKeyboardLayout`, which defaults to `"us"`.

The module always includes `fcitx5-gtk` and adds these packages when their input
methods are selected and the packages are available in your Nixpkgs.

| Input method | Package |
| --- | --- |
| `anthy` | `fcitx5-anthy` |
| `bamboo` | `fcitx5-bamboo` |
| `chewing` | `fcitx5-chewing` |
| `hangul` | `fcitx5-hangul` |
| `mozc` | `fcitx5-mozc` |
| `pinyin`, `shuangpin` | `qt6Packages.fcitx5-chinese-addons` |
| `rime` | `fcitx5-rime` |
| `skk` | `fcitx5-skk` |

Use `i18nWithFcitx5.addons` for additional packages. An explicitly listed
package with the same name takes precedence over an inferred addon. For
example, select `mozc` and add `pkgs.fcitx5-mozc-ut` to use Mozc UT.

## Customize the defaults

- Set `i18nWithFcitx5.wayland` to `true` or `false` to override automatic
  Wayland detection. The default is `null`.
- Set `i18nWithFcitx5.ignoreUserConfig = false` to let Fcitx read your user
  configuration. The default is `true`.
- Set `i18nWithFcitx5.enable24HourTime = true` to default `LC_TIME` to
  `C.UTF-8`. The default is `false`.

Use `i18nWithFcitx5.settings` to override individual Fcitx5 settings.

```nix
{
  i18nWithFcitx5.settings = {
    globalOptions.Behavior.DefaultPageSize = 9;
  };
}
```

## Emoji picker

`i18nWithFcitx5.emojiSelector` selects one backend. The default is `"im-emoji-picker"`.
Set it to `true` to use the default picker or `false` to opt out.

| Value | How it works |
| --- | --- |
| [`"im-emoji-picker"`](https://github.com/GaZaTu/im-emoji-picker) | Loads the picker as an Fcitx5 addon. On Plasma, the Home Manager module keeps focus on the original app and uses the Popup layer on Plasma 6. This means when renaming files or doing anything else that requires persistent focus, the emoji picker won't interrupt. To change between views (Most Recently Used/List/Kaomoji), use `Tab`/`Shift+Tab`. |
| [`"emojilla"`](https://gitlab.com/artemp841/emojilla) | Runs the picker with its Fcitx5 addon for inserting emoji. This takes the focus away from the original app, so sometimes doesn't work in certain fields. It also doesn't let you input multiple emojis at once. However, it does have a more fleshed-out emoji list viewer complete with categories. |
| `"quick-phrase"` | Enables the built-in Fcitx5 Emoji and Quick Phrase addons. Use the shortcut in a text field to search for emojis or phrases. |

```nix
i18nWithFcitx5.emojiSelector = "emojilla";
i18nWithFcitx5.emojiSelectorShortcut = "Alt+Shift+semicolon";
```

The shortcut defaults to `Super+.`. You can also spell it `Super+period`.
Plasma displays the Super key as Meta. The Home Manager integration clears
Plasma's built-in emoji shortcut whenever a picker is enabled, even if you
choose a different shortcut. Set `emojiSelector = false` to leave Plasma's
binding alone. The
[`im-emoji-picker` window rules](https://github.com/GaZaTu/im-emoji-picker/issues/13#issuecomment-3432131198)
are added to `programs.plasma.window-rules` alongside your own rules.

### Emoji selector configuration

Set `emojiSelectorConfig` in Home Manager:

```nix
i18nWithFcitx5 = {
  enable = true;
  emojiSelectorConfig = {
    im-emoji-picker.General.closeAfterFirstInput = true;
    emojilla.general.columns = 10;
  };
};
```

Set a key to `null` to remove it.

[im-emoji-picker settings](https://github.com/GaZaTu/im-emoji-picker#settings-) · [Emojilla settings](https://gitlab.com/artemp841/emojilla/-/blob/main/docs/CONFIGURATION.adoc#user-content-configuration-config-toml)

## Compatibility

The module sets `GLFW_IM_MODULE=ibus` for GLFW applications such as Kitty and
disables the duplicate Fcitx XDG autostart service when available.
[Fcitx setup notes](https://www.fcitx-im.org/wiki/Setup_Fcitx_5#Other_less_common_setup) ·
[Duplicate autostart discussion](https://discourse.nixos.org/t/prevent-installed-service-from-autostarting-fcitx5/42685)

## Updating the XKB layout list

The module reads a checked-in list of layout IDs so evaluation works with
import-from-derivation disabled. To refresh the list, run the generator
with the newer `xkeyboard-config` package’s `base.lst` and update the version
comment in `modules/fcitx5-i18n.nix`.

```sh
python3 scripts/xkb-layouts.py /path/to/xkeyboard-config/share/X11/xkb/rules/base.lst > lib/xkb-layouts.txt
```

## Tests

Run `nix flake check --option allow-import-from-derivation false` to build
the picker packages and test the NixOS and Home Manager configuration,
including shortcut handling and per-user settings activation. GitHub
Actions runs these checks on pushes and pull requests.

[MIT License](LICENSE)
