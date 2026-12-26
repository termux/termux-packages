TERMUX_PKG_HOMEPAGE=https://www.polyphone-soundfonts.com/
TERMUX_PKG_DESCRIPTION="An open-source soundfont editor for creating musical instruments"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=2.7.4
TERMUX_PKG_SRCURL="https://github.com/davy7125/polyphone/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9d4fe0fb2da5015ba6a91331f74cc2ecb7e74c60a41aa26d4d414690b28f0df0
TERMUX_PKG_DEPENDS="libc++, libflac, libogg, librtmidi, libvorbis, libsndfile, openssl, pulseaudio, qt6-qtbase, qt6-qtsvg, zlib"
TERMUX_PKG_BUILD_DEPENDS="qt6-qtbase-cross-tools, qt6-qttools-cross-tools"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DPOLYPHONE_QT_VERSION=6
-DPOLYPHONE_LOCAL_RTAUDIO=ON
"

termux_step_pre_configure() {
	TERMUX_PKG_SRCDIR+="/sources"
}
