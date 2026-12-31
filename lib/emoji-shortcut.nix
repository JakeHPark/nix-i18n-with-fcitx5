lib: shortcut:

let
  parts = lib.splitString "+" shortcut;
  punctuation = {
    "." = "period";
    "," = "comma";
    "/" = "slash";
    ";" = "semicolon";
    "'" = "apostrophe";
    "`" = "grave";
    "\\" = "backslash";
    "-" = "minus";
    "=" = "equal";
    "[" = "bracketleft";
    "]" = "bracketright";
  };
  keyNames = lib.mapAttrs' (symbol: name: lib.nameValuePair name symbol) punctuation;
  fcitxModifiers = {
    meta = "Super";
    super = "Super";
    ctrl = "Control";
    control = "Control";
    alt = "Alt";
    shift = "Shift";
  };
  plasmaModifiers = {
    super = "Meta";
    meta = "Meta";
    control = "Ctrl";
    ctrl = "Ctrl";
    alt = "Alt";
    shift = "Shift";
  };
  format = translate: lib.concatMapStringsSep "+" translate parts;
in
{
  fcitx = format (part: fcitxModifiers.${lib.toLower part} or punctuation.${part} or part);
  plasma = format (part: plasmaModifiers.${lib.toLower part} or keyNames.${lib.toLower part} or part);
}
