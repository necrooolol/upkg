#!/usr/bin/env bash
set -e

URL="$1"
if [ -z "$URL" ]; then
    echo "Usage: $0 <github-url>"
    exit 1
fi

REPO_NAME=$(basename "$URL" .git)
WORK_DIR="/tmp/upkg-build-$REPO_NAME"
PREFIX="/usr/local/upkg/$REPO_NAME"  
echo "Building $REPO_NAME from $URL"

git clone --depth 1 "$URL" "$WORK_DIR"
cd "$WORK_DIR" || exit 1

if [ -f "configure" ]; then
    ./configure --prefix="$PREFIX"
    make
    make install
elif [ -f "CMakeLists.txt" ]; then
    mkdir -p build && cd build
    cmake .. -DCMAKE_INSTALL_PREFIX="$PREFIX"
    make
    make install
elif [ -f "Makefile" ]; then
    make PREFIX="$PREFIX"
    make install PREFIX="$PREFIX"
elif [ -f "setup.py" ]; then
    python setup.py install --prefix="$PREFIX"
elif [ -f "go.mod" ]; then
    mkdir -p "$PREFIX/bin"
    go build -o "$PREFIX/bin/$REPO_NAME"
elif [ -f "Cargo.toml" ]; then
    cargo install --root "$PREFIX"
else
    echo "Error: unknown build system"
    exit 1
fi

MANIFEST_DIR="/var/lib/upkg"
if [ -w "/var/lib" ]; then
    mkdir -p "$MANIFEST_DIR"
    echo "$PREFIX" > "$MANIFEST_DIR/$REPO_NAME.prefix"
    find "$PREFIX" -type f > "$MANIFEST_DIR/$REPO_NAME.files"
fi

if [ -d "$PREFIX/bin" ]; then
    mkdir -p /usr/local/bin
    for file in "$PREFIX/bin/"*; do
        if [ -f "$file" ]; then
            ln -sf "$file" "/usr/local/bin/$(basename "$file")"
            echo "Symlink: /usr/local/bin/$(basename "$file")"
        fi
    done
fi

echo "Done. Installed in $PREFIX"