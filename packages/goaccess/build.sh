TERMUX_PKG_HOMEPAGE=https://goaccess.io
TERMUX_PKG_DESCRIPTION="An open source real-time web log analyzer and interactive viewer"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.13.1"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://tar.goaccess.io/goaccess-$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=52d4ccaecba4d17342f5c2eb7a89f1ba23b3218289d79f598497d0b36feeeaaf
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="ncurses, openssl"
TERMUX_PKG_BUILD_IN_SRC=true

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--enable-utf8
--with-openssl"
