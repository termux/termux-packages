#!/usr/bin/env bash
# TEMP: build a universal termux-app debug APK with bootstraps generated from
# CI-built debs, laid out as <debs-by-arch>/<arch>/debs/*.deb.
# Usage: build-termux-app.sh <debs-by-arch> <workdir>

set -euo pipefail

TERMUX_APP_COMMIT=29e2f153cbc2434c7a448b16125cd800889ccf15
SCRIPT_DIR=$(dirname "$(realpath "$0")")
DEBS_BY_ARCH=$(realpath "$1")
WORKDIR=$(realpath -m "$2")
APP_DIR="$WORKDIR/termux-app"

rm -rf "$WORKDIR"
mkdir -p "$APP_DIR"
curl -fsSL "https://github.com/termux/termux-app/archive/$TERMUX_APP_COMMIT.tar.gz" | tar xz --strip-components=1 -C "$APP_DIR"
for patch in "$SCRIPT_DIR"/*.patch; do
	patch -d "$APP_DIR" -p1 --forward --no-backup-if-mismatch < "$patch"
done

for arch in aarch64 arm i686 x86_64; do
	mkdir -p "$DEBS_BY_ARCH/$arch/dists/stable/main/binary-$arch"
	(cd "$DEBS_BY_ARCH/$arch" && dpkg-scanpackages debs > "dists/stable/main/binary-$arch/Packages")
	(cd "$APP_DIR/app/src/main/cpp" && "$SCRIPT_DIR/../generate-bootstraps.sh" --architectures "$arch" --repository "file://$DEBS_BY_ARCH/$arch")
	sha256=$(sha256sum "$APP_DIR/app/src/main/cpp/bootstrap-$arch.zip" | cut -d' ' -f1)
	sed -i -E "s/(downloadBootstrap\(\"$arch\", \")[0-9a-f]{64}/\1$sha256/" "$APP_DIR/app/build.gradle"
done

(cd "$APP_DIR" && TERMUX_SPLIT_APKS_FOR_DEBUG_BUILDS=0 ./gradlew --no-daemon assembleDebug)
mv "$APP_DIR"/app/build/outputs/apk/debug/termux-app_*_universal.apk "$WORKDIR/termux-app-multiuser_universal.apk"
