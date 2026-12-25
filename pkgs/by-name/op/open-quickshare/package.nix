{
  lib,
  rustPlatform,
  fetchFromGitHub,
  fetchPnpmDeps,
  cargo-tauri,
  nodejs,
  pkg-config,
  pnpm_10,
  pnpmConfigHook,
  protobuf,
  wrapGAppsHook3,
  dbus,
  glib-networking,
  libayatana-appindicator,
  openssl,
  webkitgtk_4_1,
  iw,
  networkmanager,
  xdg-utils,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "open-quickshare";
  version = "0.21.0";

  src = fetchFromGitHub {
    owner = "ignotusbucius";
    repo = "open-quickshare";
    tag = "v${finalAttrs.version}";
    hash = "sha256-tOB3tMIQR54Zwb+i30dB2oaufxQ3rpZhPX6wiqL9H8Y=";
  };

  sourceRoot = "${finalAttrs.src.name}/app/main";
  cargoRoot = "src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;
  cargoHash = "sha256-xj2qmCXPUb0nql7njMIoeK55QQW4VsNuqAncT90ukec=";

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs)
      pname
      version
      src
      sourceRoot
      ;
    pnpm = pnpm_10;
    fetcherVersion = 5;
    hash = "sha256-iwKpUIJ2jkuqGzgdnivCwgy1jEehVjywQwmONeGgRfA=";
  };

  nativeBuildInputs = [
    cargo-tauri.hook
    nodejs
    pkg-config
    pnpm_10
    pnpmConfigHook
    protobuf
    wrapGAppsHook3
  ];

  buildInputs = [
    dbus
    glib-networking
    libayatana-appindicator
    openssl
    webkitgtk_4_1
  ];

  postPatch = ''
    # libappindicator-sys loads the tray library with dlopen.
    substituteInPlace "$cargoDepsCopy"/*/libappindicator-sys-*/src/lib.rs \
      --replace-fail "libayatana-appindicator3.so.1" "${libayatana-appindicator}/lib/libayatana-appindicator3.so.1"

    # File manager and autostart entries need the wrapper, not the hidden executable.
    substituteInPlace src-tauri/src/integration.rs "$cargoDepsCopy"/*/tauri-plugin-autostart-*/src/lib.rs \
      --replace-fail 'current_exe()' 'current_exe().map(|p| p.with_file_name("open-quickshare"))'
  '';

  postCheck = ''
    pnpm exec vitest run
  '';

  postInstall = ''
    # Upstream's compatibility launcher conflicts with the separate rquickshare package.
    rm "$out/bin/rquickshare"
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix PATH : ${
        lib.makeBinPath [
          iw
          networkmanager
          xdg-utils
        ]
      }
    )
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Send and receive files over Bluetooth and Wi-Fi using Android's Quick Share protocol";
    homepage = "https://github.com/ignotusbucius/open-quickshare";
    changelog = "https://github.com/ignotusbucius/open-quickshare/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ jaredmontoya ];
    mainProgram = "open-quickshare";
    platforms = lib.platforms.linux;
  };
})
