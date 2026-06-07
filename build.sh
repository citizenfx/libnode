#!/usr/bin/env bash
export CC="clang"
export CXX="clang++"
export CFLAGS="-fPIC -Wno-everything "
export CXXFLAGS="-g -mssse3 -fPIC -Wno-everything"
export LDFLAGS="-m64 -Wl,--build-id -fuse-ld=lld -Wl,-z,stack-size=8388608" # 8MB Stack

./configure --shared --ninja --without-npm --v8-disable-temporal-support
make -j$(nproc)

# Package libnode26.so and headers per the described CMake install layout
PKG_ROOT="${PWD}/out/pkg"
PKG_INC="${PKG_ROOT}/include/node"
PKG_LIB="${PKG_ROOT}/lib"
PKG_TAR="${PWD}/out/node26-musl-dev.tar.xz"
NODE_SO="${PWD}/out/Release/lib/libnode26.so"

copy_headers() {
  src="$1"
  dst="$2"
  # Copy only *.h, *.hpp while preserving directory structure
  find "$src" -type f \( -name '*.h' -o -name '*.hpp' \) -print0 | while IFS= read -r -d $'\0' f; do
    rel="${f#$src/}"
    install -Dm644 "$f" "${dst}/${rel}"
  done
}

# Ensure lib exists
if [ ! -f "$NODE_SO" ]; then
  echo "Error: ${NODE_SO} not found. Build may have failed." >&2
  exit 1
fi

# Stage library
mkdir -p "${PKG_LIB}"
install -Dm755 "${NODE_SO}" "${PKG_LIB}/libnode26.so"

# Stage headers matching the CMake rules
mkdir -p "${PKG_INC}"
copy_headers "${PWD}/src"                 "${PKG_INC}"
copy_headers "${PWD}/deps/uv/include"     "${PKG_INC}/uv/include"
copy_headers "${PWD}/deps/v8/include"     "${PKG_INC}/v8/include"
copy_headers "${PWD}/deps/openssl"        "${PKG_INC}/openssl"

# Create tar.xz archive
mkdir -p "$(dirname "${PKG_TAR}")"
tar -C "${PKG_ROOT}" -cJf "${PKG_TAR}" .

echo "Packaged: ${PKG_TAR}"