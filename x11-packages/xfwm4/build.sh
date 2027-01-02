TERMUX_PKG_HOMEPAGE=https://docs.xfce.org/xfce/xfwm4/start
TERMUX_PKG_DESCRIPTION="Window manager for XFCE environment"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="4.20.1"
TERMUX_PKG_SRCURL="https://archive.xfce.org/src/xfce/xfwm4/${TERMUX_PKG_VERSION%.*}/xfwm4-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=209e2cf7e3c8991b5d95050ec375ee1ca80d5c3e38d7607fdad8d81cd8f67958
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="gdk-pixbuf, glib, gtk3, libcairo, libepoxy, libwnck, libx11, libxcomposite, libxdamage, libxext, libxfce4ui, libxfce4util, libxfce4windowing, libxfixes, libxinerama, libxpresent, libxrandr, libxrender, libxres, pango, startup-notification, xfconf"
TERMUX_PKG_BUILD_DEPENDS="xfce4-dev-tools"
TERMUX_PKG_RECOMMENDS="hicolor-icon-theme"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dstartup-notification=enabled
-Drandr=enabled
-Dcompositor=enabled
-Dxsync=enabled
"

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper
}
