TERMUX_PKG_HOMEPAGE=https://github.com/jmacd/xdelta
TERMUX_PKG_DESCRIPTION="xdelta3 - VCDIFF (RFC 3284) binary diff tool"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="3.3.0"
TERMUX_PKG_SRCURL="https://github.com/jmacd/xdelta/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9602d459a314df781aab4db67de4064047f77314ae6e5fadbdd3dc8605630280
TERMUX_PKG_DEPENDS="liblzma"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"

termux_step_post_get_source() {
	# xdelta3's source code lives in a subdirectory inside its repository/tarball
	TERMUX_PKG_SRCDIR+=/xdelta3
}

termux_step_pre_configure() {
	CPPFLAGS+=" -DXD3_USE_LARGEFILE64 -D_FILE_OFFSET_BITS=64"
}
