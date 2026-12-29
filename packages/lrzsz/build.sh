TERMUX_PKG_HOMEPAGE=https://ohse.de/uwe/software/lrzsz.html
TERMUX_PKG_DESCRIPTION="Tools for zmodem/xmodem/ymodem file transfer"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.13.1"
TERMUX_PKG_SRCURL="https://ohse.de/uwe/releases/lrzsz-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=112f91059fbd118e016d800c1a5c5a1702e965d8b9bfbda6015e44e20bfb93c9
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_METHOD=repology
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--disable-Werror
--mandir=$TERMUX_PREFIX/share/man
"

termux_step_pre_configure() {
	autoreconf -vfi
}
