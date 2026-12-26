TERMUX_PKG_HOMEPAGE=https://docs.xfce.org/panel-plugins/xfce4-mailwatch-plugin/start
TERMUX_PKG_DESCRIPTION="Xfce4 Mailwatch Plugin is a multi-protocol, multi-mailbox mail watcher for the Xfce4 panel."
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.4.1"
TERMUX_PKG_SRCURL="https://archive.xfce.org/src/panel-plugins/xfce4-mailwatch-plugin/${TERMUX_PKG_VERSION%.*}/xfce4-mailwatch-plugin-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=20491cad0abadde7e9128f6bb5ecfb1fb9f4dcfb18375316aef3fe3f24311be8
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="exo, gdk-pixbuf, glib, gtk3, libcairo, libgnutls, libxfce4ui, libxfce4util, xfce4-panel"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dgnutls=enabled
-Dipv6=enabled
"
