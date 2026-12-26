TERMUX_PKG_HOMEPAGE="https://nmon.sourceforge.net/"
TERMUX_PKG_DESCRIPTION="Curses based Performance Monitor for Linux with saving performance stats to a CSV file mode"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="16t"
TERMUX_PKG_SRCURL="https://downloads.sourceforge.net/nmon/nmon${TERMUX_PKG_VERSION}_code_binaries.tar.gz"
TERMUX_PKG_SHA256=3670961c78adf3be0f40cbffbd551c8ea7e982a56e1ffa2aa12ef66cdadc2f51
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="ncurses"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_get_source() {
	local file="$TERMUX_PKG_CACHEDIR/nmon${TERMUX_PKG_VERSION}_code_binaries.tar.gz"
	termux_download "$TERMUX_PKG_SRCURL" "$file" "$TERMUX_PKG_SHA256"
	mkdir -p "$TERMUX_PKG_SRCDIR"
	tar xf "$file" -C "$TERMUX_PKG_SRCDIR"
	mv "$TERMUX_PKG_SRCDIR/nmon${TERMUX_PKG_VERSION}.c" "$TERMUX_PKG_SRCDIR/lmon.c"
}

termux_step_pre_configure() {
	case $TERMUX_ARCH in
		aarch64 | arm ) CPPFLAGS+=" -DARM" ;;
		* ) CPPFLAGS+=" -DX86" ;;
	esac
}

termux_step_make() {
	$CC $CFLAGS $CPPFLAGS "$TERMUX_PKG_SRCDIR/lmon.c" -o nmon $LDFLAGS -lncurses -lm
}

termux_step_make_install() {
	install -Dm700 -t $TERMUX_PREFIX/bin nmon
}
