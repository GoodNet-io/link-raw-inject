{ stdenv
, cmake
, ninja
, pkg-config
, zstd
, goodnet-core
, lib
}:

stdenv.mkDerivation {
  pname   = "goodnet-link-raw-inject";
  version = "1.0.0";
  src     = ./.;
  nativeBuildInputs = [ cmake ninja pkg-config ];
  buildInputs       = [ goodnet-core zstd ];
  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=Release"
    "-DBUILD_TESTING=OFF"
  ];
  doCheck = false;

  meta = {
    description = "GoodNet plugin: Transparent bridge that exposes goodnetd to plain TCP clients.";
    license     = lib.licenses.asl20; # Apache-2.0
    platforms   = lib.platforms.linux;
  };
}
