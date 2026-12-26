TERMUX_PKG_HOMEPAGE=https://github.com/muellan/clipp
TERMUX_PKG_DESCRIPTION="Command line interfaces for modern C++"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=1.5.0
TERMUX_PKG_SRCURL="https://github.com/muellan/clipp/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ec25108868658bb7a614264c32abaa3bccd1167a4c92b9e458e3edd6eee8651e
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make_install() {
	install -Dm600 -t $TERMUX_PREFIX/include include/clipp.h
}
