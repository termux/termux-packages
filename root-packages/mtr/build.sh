TERMUX_PKG_HOMEPAGE=https://github.com/traviscross/mtr
TERMUX_PKG_DESCRIPTION="Network diagnostic tool"
TERMUX_PKG_LICENSE="GPL-2.0, BSD 3-Clause"
TERMUX_PKG_LICENSE_FILE="BSDCOPYING, COPYING"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.97"
TERMUX_PKG_SRCURL="https://github.com/traviscross/mtr/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ac613e53c982300f3c6c1111be0e07e27271a7fec8a15d37f1c32a7a8c365d75
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_DEPENDS="ncurses"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="--without-gtk"

termux_step_pre_configure() {
	cp "${TERMUX_PKG_BUILDER_DIR}"/hsearch/* "${TERMUX_PKG_SRCDIR}"/portability

	cd "${TERMUX_PKG_SRCDIR}"
	./bootstrap.sh

	export CFLAGS+=" -Wno-implicit-function-declaration"
}
