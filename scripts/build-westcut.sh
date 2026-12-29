#!/bin/bash
# Builds a portable Westcut (qimgv fork) package for Windows x64.
# Runs in an MSYS2 UCRT64 shell (MSYS2 is phasing out the MINGW64 environment
# that upstream's scripts/build-qimgv.sh relies on). Uses Qt6 from MSYS2 and a
# current mpv from shinchiro/mpv-winbuild-cmake.
# Result: <repo>/$BUILD_NAME (folder), ready to be zipped.
set -euo pipefail

SCRIPTS_DIR=$(dirname "$(readlink -f "$0")")
SRC_DIR=$(dirname "$SCRIPTS_DIR")
BUILD_DIR=$SRC_DIR/build
EXT_DIR=$SRC_DIR/_external
MPV_DIR=$EXT_DIR/mpv
PREFIX=${MSYSTEM_PREFIX:-/ucrt64}
PKG=mingw-w64-ucrt-x86_64
BUILD_NAME=${BUILD_NAME:-westcut-x64_$(date +%Y%m%d)-$(git -C "$SRC_DIR" rev-parse --short HEAD)}
PACKAGE_DIR=$SRC_DIR/$BUILD_NAME
MPV_RELEASE=${MPV_RELEASE:-latest}   # or a release tag such as 20261210

rm -rf "$BUILD_DIR" "$EXT_DIR" "$PACKAGE_DIR"
mkdir -p "$BUILD_DIR" "$EXT_DIR"

# ------------------------------------------------------------------------------
echo "== INSTALLING BUILD DEPS"
pacman -S --noconfirm --needed wget \
    $PKG-gcc $PKG-cmake $PKG-ninja $PKG-pkgconf \
    $PKG-qt6-base $PKG-qt6-svg $PKG-qt6-tools \
    $PKG-exiv2
# Extra image formats. qt6-imageformats: webp, tiff, icns, tga...
# kimageformats (KDE, Qt6) + codec libs: avif, heif/heic, jxl, raw (via libraw),
# jp2, exr, psd... Installed one by one so a renamed/removed package doesn't
# break the whole build.
for p in qt6-imageformats kimageformats libavif libheif libjxl libraw openjpeg2; do
    pacman -S --noconfirm --needed $PKG-$p || echo "WARNING: optional package $PKG-$p not installed"
done

# ------------------------------------------------------------------------------
echo "== GETTING MPV ($MPV_RELEASE)"
if [[ "$MPV_RELEASE" == "latest" ]]; then
    MPV_API=https://api.github.com/repos/shinchiro/mpv-winbuild-cmake/releases/latest
else
    MPV_API=https://api.github.com/repos/shinchiro/mpv-winbuild-cmake/releases/tags/$MPV_RELEASE
fi
MPV_URLS=$(wget -qO- "$MPV_API" | grep -o '"browser_download_url": *"[^"]*"' | sed 's/.*"\(https[^"]*\)"/\1/')
MPV_DEV_URL=$(echo "$MPV_URLS" | grep '/mpv-dev-x86_64-[0-9]' | head -1)
MPV_EXE_URL=$(echo "$MPV_URLS" | grep '/mpv-x86_64-[0-9]' | head -1)
[[ -n "$MPV_DEV_URL" && -n "$MPV_EXE_URL" ]] || { echo "ERROR: mpv downloads not found"; exit 1; }
echo "mpv dev package: $MPV_DEV_URL"
echo "mpv player:      $MPV_EXE_URL"
mkdir -p "$MPV_DIR"/{include,lib/x86_64,bin/x86_64,_tmp}
cd "$MPV_DIR/_tmp"
wget --progress=dot:mega -O mpv-dev.7z "$MPV_DEV_URL"
wget --progress=dot:mega -O mpv.7z "$MPV_EXE_URL"
7z x mpv-dev.7z -odev -y > /dev/null
7z x mpv.7z -oplayer -y > /dev/null
# layout expected by plugins/player_mpv/CMakeLists.txt
cp -r dev/include/mpv "$MPV_DIR/include/"
cp dev/libmpv.dll.a "$MPV_DIR/lib/x86_64/"
cp dev/libmpv-2.dll player/mpv.exe "$MPV_DIR/bin/x86_64/"
cd "$SRC_DIR"
rm -rf "$MPV_DIR/_tmp"

# ------------------------------------------------------------------------------
# ffmpeg/ffprobe for video export: static GPL build (includes NVENC/libx265/libx264)
# from FFmpeg-Builds, newest stable release line. FFMPEG_ZIP overrides the asset name.
echo "== GETTING FFMPEG"
FF_DIR=$EXT_DIR/ffmpeg
mkdir -p "$FF_DIR"
FF_URLS=$(wget -qO- https://api.github.com/repos/FFmpeg-Builds/FFmpeg-Builds/releases/tags/latest \
          | grep -o '"browser_download_url": *"[^"]*"' | sed 's/.*"\(https[^"]*\)"/\1/')
if [[ -n "${FFMPEG_ZIP:-}" ]]; then
    FF_URL=$(echo "$FF_URLS" | grep "/$FFMPEG_ZIP\$" | head -1)
else
    FF_URL=$(echo "$FF_URLS" | grep -E '/ffmpeg-n[0-9.]+-latest-win64-gpl-[0-9.]+\.zip$' | sort -V | tail -1)
fi
[[ -n "$FF_URL" ]] || { echo "ERROR: ffmpeg download not found"; exit 1; }
echo "ffmpeg: $FF_URL"
wget --progress=dot:giga -O "$FF_DIR/ffmpeg.zip" "$FF_URL"
7z e "$FF_DIR/ffmpeg.zip" -o"$FF_DIR" '*/bin/ffmpeg.exe' '*/bin/ffprobe.exe' -r -y > /dev/null
rm "$FF_DIR/ffmpeg.zip"
test -f "$FF_DIR/ffmpeg.exe" && test -f "$FF_DIR/ffprobe.exe"

# ------------------------------------------------------------------------------
echo "== BUILDING"
cmake -S "$SRC_DIR" -B "$BUILD_DIR" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DUSE_QT5=OFF \
    -DEXIV2=ON \
    -DOPENCV_SUPPORT=OFF \
    -DVIDEO_SUPPORT=ON \
    -DMPV_DIR="$MPV_DIR" \
    -DWESTCUT_VERSION="${BUILD_NAME#westcut-x64_}"
ninja -k 0 -C "$BUILD_DIR"   # -k 0: report all compile errors, not just the first

# ------------------------------------------------------------------------------
echo "== PACKAGING $BUILD_NAME"
mkdir -p "$PACKAGE_DIR/plugins"
cp "$BUILD_DIR/qimgv/westcut.exe" "$PACKAGE_DIR/"
cp "$BUILD_DIR/plugins/player_mpv/player_mpv.dll" "$PACKAGE_DIR/plugins/"
if [[ -d "$BUILD_DIR/qimgv/translations" ]]; then
    cp -r "$BUILD_DIR/qimgv/translations" "$PACKAGE_DIR/"
fi
cp "$MPV_DIR/bin/x86_64/libmpv-2.dll" "$MPV_DIR/bin/x86_64/mpv.exe" "$PACKAGE_DIR/"
cp "$FF_DIR/ffmpeg.exe" "$FF_DIR/ffprobe.exe" "$PACKAGE_DIR/"

# Qt plugins (placed next to the exe, where Qt looks by default)
QT_PLUGINS=$PREFIX/share/qt6/plugins
for d in platforms imageformats iconengines styles printsupport tls networkinformation; do   # tls: https for the updater
    if [[ -d "$QT_PLUGINS/$d" ]]; then
        mkdir -p "$PACKAGE_DIR/$d"
        cp "$QT_PLUGINS/$d"/*.dll "$PACKAGE_DIR/$d/" 2>/dev/null || true
    fi
done

# Copy every MSYS2 DLL that the exe/plugins need, recursively.
echo "-- resolving DLL dependencies"
for i in 1 2 3 4 5 6 7 8; do
    NEW=0
    while IFS= read -r dll; do
        name=$(basename "$dll")
        if [[ ! -f "$PACKAGE_DIR/$name" ]]; then
            cp "$dll" "$PACKAGE_DIR/"
            NEW=1
        fi
    done < <(find "$PACKAGE_DIR" -name '*.exe' -o -name '*.dll' | grep -v -e 'libmpv-2.dll' -e '/mpv.exe' -e '/ffmpeg.exe' -e '/ffprobe.exe' \
             | xargs -I{} ldd "{}" 2>/dev/null | awk '{print $3}' | grep -i "^$PREFIX/bin/" | sort -u)
    [[ $NEW == 1 ]] || break
done

# misc (settings/cache go to %APPDATA%/%LOCALAPPDATA%\Westcut, see Settings)
cp -r "$SRC_DIR/qimgv/distrib/mimedata/data" "$PACKAGE_DIR/"
cp "$SRC_DIR/LICENSE" "$PACKAGE_DIR/LICENSE.txt"

echo "== PACKAGE CONTENTS"
ls -la "$PACKAGE_DIR" "$PACKAGE_DIR/plugins" "$PACKAGE_DIR/imageformats" || true
test -f "$PACKAGE_DIR/westcut.exe" && test -f "$PACKAGE_DIR/plugins/player_mpv.dll" && test -f "$PACKAGE_DIR/platforms/qwindows.dll" \
    && test -f "$PACKAGE_DIR/ffmpeg.exe" && test -f "$PACKAGE_DIR/ffprobe.exe" \
    && ls "$PACKAGE_DIR"/tls/*.dll > /dev/null
echo "== DONE: $PACKAGE_DIR"
