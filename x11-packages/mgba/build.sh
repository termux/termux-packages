TERMUX_PKG_HOMEPAGE=https://mgba.io/
TERMUX_PKG_DESCRIPTION="An emulator for running Game Boy Advance games (SDL GUI)"
TERMUX_PKG_LICENSE="MPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.11.0"
TERMUX_PKG_SRCURL="https://github.com/mgba-emu/mgba/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=0aa766c19087ae34ad23d85889e540c80a459f9de49ea1b76efee160bbb7aadf
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libmgba, sdl2 | sdl2-compat"
TERMUX_PKG_BUILD_DEPENDS="ffmpeg, freetype, json-c, json-c-static, libedit, libelf, libpng, libsqlite, libzip, lua54, opengl, qt5-qtbase-cross-tools, qt5-qttools, qt5-qttools-cross-tools, zlib"
TERMUX_PKG_ANTI_BUILD_DEPENDS="sdl2-compat"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_GLES2=OFF
-DBUILD_GLES3=OFF
-DBUILD_QT=ON
-DCMAKE_POLICY_VERSION_MINIMUM=3.5
-DLUA_MATH_LIBRARY=m
-DSKIP_GIT=ON
-DUSE_EPOXY=OFF
-DUSE_LUA=5.4
-DUSE_MINIZIP=OFF
"

termux_step_pre_configure() {
	CPPFLAGS+=" -DHAVE_STRTOF_L"
}
