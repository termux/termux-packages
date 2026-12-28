TERMUX_PKG_HOMEPAGE=https://mate-desktop.org/
TERMUX_PKG_DESCRIPTION="MATE Media Tools"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.29.1"
TERMUX_PKG_SRCURL="https://github.com/mate-desktop/mate-media/releases/download/v$TERMUX_PKG_VERSION/mate-media-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=b25b76d57d0349ccb3e23ecde444fe3be6f97d69e16aa39f8147b9323f1cefb9
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libcanberra, libmatemixer, mate-desktop, mate-panel, gettext"
TERMUX_PKG_BUILD_DEPENDS="autoconf-archive, mate-common"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--sysconfdir=$TERMUX_PREFIX/etc
--localstatedir=$TERMUX_PREFIX/var
"
