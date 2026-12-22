TERMUX_PKG_HOMEPAGE=https://simd-everywhere.github.io/
TERMUX_PKG_DESCRIPTION="Implementations of SIMD instructions for all systems"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=0.8.4
TERMUX_PKG_SRCURL="https://github.com/simd-everywhere/simde/archive/refs/tags/v$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=922bd25ef695f5e518418170c9b91f14255eee9216447d63bc2bb61d92d39cd0
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-Dtests=false"

termux_step_post_get_source() {
	# The CMake build does not install simde.pc
	rm CMakeLists.txt
}
