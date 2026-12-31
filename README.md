# Nix i18n with Fcitx5

Declarative Fcitx5 setup for NixOS, with optional Home Manager integration
for Plasma Wayland. I use it to switch between English, French, and Korean
with `Super+Space` (called `Meta+Space` on Plasma). It also enables the
emoji selector by default, and exposes an option for 24-hour time. This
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
        { i18nWithFcitx5.enable = true; }
      ];
    };
  };
}
```

The default layouts are US English and US International. Use `Super+Space`
to cycle forward and `Shift+Super+Space` to cycle backward. The module also
installs [Emojilla](https://gitlab.com/artemp841/emojilla) for picking emoji.

### Plasma Wayland with Home Manager

If your NixOS configuration already imports Home Manager, add this block to
the flake’s `modules` list. Replace `my-user` with your username.

```nix
{
  home-manager.sharedModules = [
    nix-i18n-with-fcitx5.homeManagerModules.default
  ];
  home-manager.users.my-user.i18nWithFcitx5.enable = true;
}
```

When Home Manager can see that Plasma 5 or 6 is enabled in NixOS, it uses
[Nix Home Utils](https://github.com/JakeHPark/nix-home-utils) to set the Wayland
input method in `~/.config/kwinrc`. When Emojilla is enabled, it also assigns
`Meta+.` to Emojilla in place of Plasma’s built-in emoji picker. Log out and
back in after the first rebuild to load the addon and shortcut. With
Emojilla enabled, the module uses the standard Fcitx5 launcher recommended
by Emojilla. The Home Manager option `i18nWithFcitx5.waylandLauncher` overrides
the desktop file it uses.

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

`i18nWithFcitx5.emojiSelector` defaults to `true`. The NixOS module installs
Emojilla, starts its daemon with the graphical session, and loads the Fcitx5
addon so a selection can be inserted into the focused text field. Set the
option to `false` to opt out.

On X11, Emojilla handles `Super+.` itself. On Plasma Wayland, the companion
Home Manager module sets the shortcut as described above. On other Wayland
compositors, bind `Super+.` to `emojilla toggle` in your compositor configuration.

The picker and Fcitx5 addon are built from the same Emojilla revision in
`flake.lock`. The [update workflow](.github/workflows/update-emojilla.yml)
checks for a new revision daily and pushes the updated pin after both builds pass.

## Compatibility

The module sets `GLFW_IM_MODULE=ibus` for GLFW applications such as Kitty and
disables the duplicate Fcitx XDG autostart service when available.
[Fcitx setup notes](https://www.fcitx-im.org/wiki/Setup_Fcitx_5#Other_less_common_setup) ·
[Duplicate autostart discussion](https://discourse.nixos.org/t/prevent-installed-service-from-autostarting-fcitx5/42685)

[MIT License](LICENSE)
