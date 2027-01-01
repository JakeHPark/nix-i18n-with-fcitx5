#!/usr/bin/env bash
set -euo pipefail

export HOME="$PWD/home"
config="$HOME/custom config"
ini="$config/gazatu.xyz/im-emoji-picker.ini"
toml="$config/emojilla/config.toml"

sed "s|/home/fixture|$HOME|g" "$1" > im-activation
sed "s|/home/fixture|$HOME|g" "$2" > emojilla-activation

DRY_RUN=1 bash im-activation | grep 'would patch' >/dev/null
DRY_RUN=1 bash emojilla-activation | grep 'would patch' >/dev/null
test ! -e "$HOME"

mkdir -p "$(dirname "$ini")" "$(dirname "$toml")"
printf '[General]\ngendersDisabled=true\n' > "$ini"
printf '# preserved\n[general]\ncolumns = 5\ntheme = "system"\n' > "$toml"
cp "$toml" original.toml

bash im-activation
grep -q '^closeAfterFirstInput=true$' "$ini"
grep -q '^gendersDisabled=true$' "$ini"
cmp "$toml" original.toml
cp "$ini" updated.ini

bash emojilla-activation
grep -q '^columns = 10$' "$toml"
grep -q '^theme = "system"$' "$toml"
grep -q '^# preserved$' "$toml"
cmp "$ini" updated.ini
