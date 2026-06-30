#!/bin/bash
# Build the OrioleDB extension for PGlite/WASM and package it as a loadable
# extension tarball (orioledb.tar.gz), mirroring build-postgis.sh.
#
# Called from build-pglite.sh with CWD = postgres-pglite/pglite and the install
# tree on PATH (pg_config available). Relies on $PGLITE_CFLAGS being exported.
#
# OrioleDB links: zstd (real, built here), curl (stub - S3 disabled in PGlite),
# ssl/crypto (real, from the builder image's WASM OpenSSL).
set -euo pipefail

echo "=== Building orioledb (WASM) ==="

INSTALL_PREFIX="${INSTALL_PREFIX:-/install/libs}"
INSTALL_FOLDER="${INSTALL_FOLDER:-/pglite}"
ARCHIVE_DIR="${ARCHIVE_DIR:-/pglite/extensions/other}"
PGLITE_DIR="$(pwd)"                       # postgres-pglite/pglite
STUBS_DIR="$PGLITE_DIR/orioledb-stubs"
OB_DIR="$PGLITE_DIR/other_extensions/orioledb"
ZSTD_VERSION="${ZSTD_VERSION:-1.5.6}"
ORIOLEDB_PATCHSET_VERSION="${ORIOLEDB_PATCHSET_VERSION:-1}"

mkdir -p "$INSTALL_PREFIX/lib" "$INSTALL_PREFIX/include" "$ARCHIVE_DIR"

# --- 1. Build libzstd.a for WASM (not present in the builder image) ----------
if [ ! -f "$INSTALL_PREFIX/lib/libzstd.a" ]; then
    echo "--- building libzstd $ZSTD_VERSION ---"
    ZSTD_SRC="/tmp/zstd-$ZSTD_VERSION"
    if [ ! -d "$ZSTD_SRC" ]; then
        curl -fsSL "https://github.com/facebook/zstd/releases/download/v$ZSTD_VERSION/zstd-$ZSTD_VERSION.tar.gz" -o /tmp/zstd.tar.gz
        tar -xzf /tmp/zstd.tar.gz -C /tmp
    fi
    # Pure-C, single-threaded build matching the pglite ABI.
    emmake make -C "$ZSTD_SRC/lib" -j \
        CFLAGS="$PGLITE_CFLAGS -fPIC" \
        ZSTD_LIB_COMPRESSION=1 ZSTD_LIB_DECOMPRESSION=1 \
        ZSTD_MULTITHREAD_SUPPORT=0 \
        libzstd.a
    cp "$ZSTD_SRC/lib/libzstd.a" "$INSTALL_PREFIX/lib/"
    cp "$ZSTD_SRC/lib/zstd.h" "$ZSTD_SRC/lib/zdict.h" "$ZSTD_SRC/lib/zstd_errors.h" "$INSTALL_PREFIX/include/" 2>/dev/null || \
        cp "$ZSTD_SRC/lib/zstd.h" "$INSTALL_PREFIX/include/"
else
    echo "--- libzstd.a already present, skipping ---"
fi

# --- 2. Build the libcurl stub (S3 is disabled; satisfies link only) ---------
echo "--- building libcurl stub ---"
emcc $PGLITE_CFLAGS -fPIC -I"$STUBS_DIR" -c "$STUBS_DIR/curl_stub.c" -o /tmp/curl_stub.o
emar rcs "$INSTALL_PREFIX/lib/libcurl.a" /tmp/curl_stub.o

# --- 3. Build the orioledb side module ---------------------------------------
echo "--- building orioledb extension ---"
pushd "$OB_DIR" >/dev/null

# Generated stopevents headers (the Makefile calls python3 stopevents_gen.py).
python3 stopevents_gen.py || true

# SHLIB_LINK in orioledb's Makefile already appends -lzstd -lcurl -lssl -lcrypto.
# We add the WASM lib search path and side-module link flags via LDFLAGS_SL, and
# point the curl stub header + orioledb's own includes via PG_CPPFLAGS.
emmake make USE_PGXS=1 -j1 \
    ORIOLEDB_PATCHSET_VERSION="$ORIOLEDB_PATCHSET_VERSION" \
    PG_CPPFLAGS="-I$OB_DIR/include -I$STUBS_DIR -I$INSTALL_PREFIX/include" \
    CFLAGS_SL="-sWASM_BIGINT $PGLITE_CFLAGS" \
    LDFLAGS_SL="$PGLITE_CFLAGS -sWASM_BIGINT -sSIDE_MODULE=1 -L$INSTALL_PREFIX/lib -Wno-unused-function" \
    orioledb.so

# --- 4. Stage + package as an extension tarball ------------------------------
echo "--- packaging orioledb.tar.gz ---"
DESTDIR="/tmp/extensions/build/orioledb"
rm -rf "$DESTDIR"
mkdir -p "$DESTDIR/$INSTALL_FOLDER"/{lib,share/postgresql/extension}
emmake make USE_PGXS=1 \
    ORIOLEDB_PATCHSET_VERSION="$ORIOLEDB_PATCHSET_VERSION" \
    install DESTDIR="$DESTDIR"

mkdir -p "$ARCHIVE_DIR"
cd "$DESTDIR/$INSTALL_FOLDER"
files=$(find . -type f -o -type l | sed 's|^\./||')
tar -czf "$ARCHIVE_DIR/orioledb.tar.gz" $files
echo "=== orioledb.tar.gz written to $ARCHIVE_DIR ==="
popd >/dev/null
