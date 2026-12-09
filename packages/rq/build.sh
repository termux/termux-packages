TERMUX_PKG_HOMEPAGE=https://github.com/dflemstr/rq
TERMUX_PKG_DESCRIPTION="A tool for doing record analysis and transformation"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=1.0.4
TERMUX_PKG_REVISION=2
TERMUX_PKG_SRCURL="https://github.com/dflemstr/rq/archive/refs/tags/v$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=4c3fc4427d02271c93a2cf4a784887982e97f9aba4946900aad1a35b142f9a47
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust
}
