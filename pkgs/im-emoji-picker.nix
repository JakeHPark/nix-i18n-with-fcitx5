{
  stdenv,
  cmake,
  fcitx5,
  qtbase,
  qtwayland,
  src,
}:

stdenv.mkDerivation {
  pname = "im-emoji-picker";
  version = "1.1.1";
  inherit src;

  nativeBuildInputs = [ cmake ];
  buildInputs = [ fcitx5 qtbase ];
  cmakeFlags = [ "-DONLY_FCITX5=ON" ];
  dontWrapQtApps = true;

  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail 'set(CMAKE_INSTALL_PREFIX /usr)' "" \
      --replace-fail '/lib64/fcitx5' '/lib/fcitx5' \
      --replace-fail '  install(CODE "execute_process(COMMAND touch /usr/share/icons/hicolor)")' ""

    # The Qt window is created inside the Fcitx process, so no app wrapper runs.
    substituteInPlace src/EmojiPickerWindow.cpp --replace-fail \
      '  QApplication app{argc, argv};' \
      '  QCoreApplication::addLibraryPath("${qtbase.bin}/${qtbase.qtPluginPrefix}");
      QCoreApplication::addLibraryPath("${qtwayland.bin}/${qtbase.qtPluginPrefix}");
      QApplication app{argc, argv};'
  '';
}
