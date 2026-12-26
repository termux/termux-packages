TERMUX_PKG_HOMEPAGE=https://www.praat.org
TERMUX_PKG_DESCRIPTION="Doing phonetics by computer"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="7.0.04"
TERMUX_PKG_SRCURL="https://github.com/praat/praat/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=06491730b4ea633bcb788706185f7c91c067d4181f978976c692055fabaf345b
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="atk, gdk-pixbuf, glib, gtk3, harfbuzz, libc++, libcairo, pango, pulseaudio, zlib"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_get_source() {
	rm -f meson.build
	sed -i 's/ -no-pie//g' Makefile
}

termux_step_pre_configure() {
	export PRAAT_AUDIO=pulseaudio
}

termux_step_make() {
	make AR="$AR" CC="$CC" CXX="$CXX" LINKER_COMMAND="$CXX"
}

termux_step_make_install() {
	install -Dm700 -t $TERMUX_PREFIX/bin praat
}
