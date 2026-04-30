#!/bin/sh
cd node
for f in ../patches/*.patch; do
    echo "Applying $f..."
    git apply --reject --whitespace=fix "$f"
done

apk add --no-cache git bash binutils-gold curl gnupg libgcc linux-headers make python3 ccache xz libatomic clang clang-dev clang-libs llvm-dev lld libc-dev musl musl-dev musl-dbg gcc g++

export CC="clang"
export CXX="clang++"
export CXXFLAGS="-g -mssse3 -std=c++20"
export LDFLAGS="-m64 -lstdc++ -Wl,--build-id -fuse-ld=lld"
./configure --shared
make -j32