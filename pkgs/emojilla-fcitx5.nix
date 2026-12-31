{
  stdenv,
  cmake,
  fcitx5,
  src,
  version,
}:

stdenv.mkDerivation {
  pname = "emojilla-fcitx5";
  inherit src version;

  sourceRoot = "source/integrations/fcitx5";
  nativeBuildInputs = [ cmake ];
  buildInputs = [ fcitx5 ];
}
