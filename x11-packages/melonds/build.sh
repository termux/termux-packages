TERMUX_PKG_HOMEPAGE=https://melonds.kuribo64.net/
TERMUX_PKG_DESCRIPTION="A fast and accurate Nintendo DS emulator."
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="1.1"
TERMUX_PKG_REVISION=2
TERMUX_PKG_SRCURL="https://github.com/melonDS-emu/melonDS/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=61e339bcb18a68a17485973637d972ea628c5624d7e6b8adf6870f895d5e26fd
TERMUX_PKG_DEPENDS="faad2, libarchive, libcurl, libenet, libpcap, qt6-qtbase, qt6-qtmultimedia, qt6-qtsvg, sdl2, zstd"
TERMUX_PKG_BUILD_DEPENDS="extra-cmake-modules, qt6-qtbase-cross-tools, qt6-qtmultimedia-cross-tools, qt6-qtsvg-cross-tools"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_BUILD_TYPE=Debug
-DCMAKE_SYSTEM_NAME=Linux
"
