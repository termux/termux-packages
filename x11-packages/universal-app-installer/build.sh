TERMUX_PKG_HOMEPAGE=https://github.com/cyberhavik/universal-linux-app-installer
TERMUX_PKG_DESCRIPTION="Graphical and native Linux package installer (GTK4 + Libadwaita, requires Termux-X11)"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Saurav Kumar <saurav@idevsec.com>"
TERMUX_PKG_VERSION="1.2.1"
TERMUX_PKG_SRCURL="https://github.com/cyberhavik/universal-linux-app-installer/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=1a55307cb8c1686284128c1499723a733ca818e9f8f75ea6dc1d89218c3ce366
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="gtk4, libadwaita, libarchive"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	make CC="$CC" CFLAGS="$CFLAGS $CPPFLAGS" LDFLAGS="$LDFLAGS" \
		PKG_CFG="$PKG_CONFIG" PREFIX="$TERMUX_PREFIX"
}

termux_step_make_install() {
	make PKG_CFG="$PKG_CONFIG" PREFIX="$TERMUX_PREFIX" install
}
