TERMUX_PKG_HOMEPAGE=https://jgmenu.github.io
TERMUX_PKG_DESCRIPTION="Simple, independent, contemporary-looking X11 menu, designed for scripting, ricing and tweaking"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="4.7.1"
TERMUX_PKG_SRCURL="https://github.com/jgmenu/jgmenu/archive/refs/tags/v$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=3901a524306f2d530d32b985fa867663fb4986605ccce2d82bd8744aedbafc77
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libx11, libxrandr, pango, glib, libandroid-glob, librsvg"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper
	LDFLAGS+=" -landroid-glob"
}
