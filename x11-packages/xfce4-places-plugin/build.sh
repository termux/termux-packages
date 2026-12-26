TERMUX_PKG_HOMEPAGE=https://docs.xfce.org/panel-plugins/xfce4-places-plugin/start
TERMUX_PKG_DESCRIPTION="This plugin brings much of the functionality of GNOME Places menu to Xfce"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="JesusChapman <developer@jesuschapman.me>"
TERMUX_PKG_VERSION="1.9.1"
TERMUX_PKG_SRCURL="https://archive.xfce.org/src/panel-plugins/xfce4-places-plugin/${TERMUX_PKG_VERSION%.*}/xfce4-places-plugin-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=2d5156ca40486bf8fe1bf1e0ca079b0ceabeecd6039814d8b97e62f6d1e2f655
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="exo, gdk-pixbuf, glib, gtk3, libcairo, libnotify, libxfce4ui, libxfce4util, xfce4-panel, xfconf"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dlibnotify=enabled
"
