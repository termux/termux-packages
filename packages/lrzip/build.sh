TERMUX_PKG_HOMEPAGE=https://github.com/ckolivas/lrzip
TERMUX_PKG_DESCRIPTION="A compression utility that excels at compressing large files"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1:0.7.4"
TERMUX_PKG_SRCURL="https://github.com/ckolivas/lrzip/archive/refs/tags/v${TERMUX_PKG_VERSION#*:}.tar.gz"
TERMUX_PKG_SHA256=b0f670df08dace08773a4b9506dd92fb215f3d923652870d6c9e5d6e3f7fd8bf
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE=newest-tag
TERMUX_PKG_DEPENDS="bash, libbz2, libc++, liblz4, liblzo, zlib"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--enable-asm=no
"
# Avoid conflicting with lrzsz.
TERMUX_PKG_RM_AFTER_INSTALL="
bin/lrz
share/man/man1/lrz.1.gz
"

termux_step_pre_configure() {
	autoreconf -fi
}
