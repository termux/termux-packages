TERMUX_PKG_HOMEPAGE=https://github.com/libpwquality/libpwquality
TERMUX_PKG_DESCRIPTION="Library for password quality checking and generating random passwords"
TERMUX_PKG_LICENSE="BSD 3-Clause, GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.5.0"
TERMUX_PKG_SRCURL="https://github.com/libpwquality/libpwquality/releases/download/libpwquality-${TERMUX_PKG_VERSION}/libpwquality-${TERMUX_PKG_VERSION}.tar.bz2"
TERMUX_PKG_SHA256=d6919e7407be27828e3f1606c308562c2aa2497a33c156864056072b3d009d62
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--disable-cracklib-check
--disable-python-bindings
--disable-static
"
