TERMUX_PKG_HOMEPAGE="https://github.com/cisco/libsrtp"
TERMUX_PKG_DESCRIPTION="Library for SRTP (Secure Realtime Transport Protocol)"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.8.3"
TERMUX_PKG_SRCURL="https://github.com/cisco/libsrtp/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=dd658603493bfca0c66acee174c9655083a267f56f69d92a9d931300eb21b059
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	# force meson for pkgconfig file
	rm configure CMakeLists.txt
}
