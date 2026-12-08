TERMUX_PKG_HOMEPAGE=https://www.libssh2.org
TERMUX_PKG_DESCRIPTION="Client-side library implementing the SSH2 protocol"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.11.1"
TERMUX_PKG_REVISION=3
TERMUX_PKG_SRCURL="https://www.libssh2.org/download/libssh2-$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=d9ec76cbe34db98eec3539fe2c899d26b0c837cb3eb466a56b0f109cabf658f7
TERMUX_PKG_DEPENDS="openssl (>= 1:4.1.1), zlib"
TERMUX_PKG_PRE_DEPENDS="openssl (>= 1:4.1.1)"
TERMUX_PKG_BREAKS="libssh2-dev"
TERMUX_PKG_REPLACES="libssh2-dev"
