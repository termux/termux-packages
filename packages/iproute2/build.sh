TERMUX_PKG_HOMEPAGE="https://git.kernel.org/pub/scm/network/iproute2/iproute2.git"
TERMUX_PKG_DESCRIPTION="Utilities for controlling networking"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="7.4.0"
TERMUX_PKG_SRCURL="https://git.kernel.org/pub/scm/network/iproute2/iproute2.git/snapshot/iproute2-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=f4bc97627b4255dfe0f6d73b63f475cccc16c027a0fe8cf5ccc26d944b490245
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libandroid-glob, libandroid-support"
TERMUX_PKG_BUILD_IN_SRC=true

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="--color=auto"

termux_step_pre_configure() {
	CFLAGS+=" -fPIC"
	LDFLAGS+=" -landroid-glob"
}
