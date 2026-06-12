{
  ffmpeg,
  lib,
  makeWrapper,
  rustPlatform,
  vulkan-loader,
}:

rustPlatform.buildRustPackage {
  pname = "wallpaper-render";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./Cargo.toml
      ./Cargo.lock
      ./src
    ];
  };

  cargoLock.lockFile = ./Cargo.lock;

  nativeBuildInputs = [ makeWrapper ];

  # wgpu loads Vulkan at runtime; the ICD comes from the host driver (/run/opengl-driver).
  postInstall = ''
    wrapProgram $out/bin/wallpaper-render \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ vulkan-loader ]}
  '';

  meta.mainProgram = "wallpaper-render";
}
