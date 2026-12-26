TERMUX_PKG_HOMEPAGE="https://github.com/bee-san/RustScan"
TERMUX_PKG_DESCRIPTION="The modern,fast,smart and effective port scanner"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="Krishna Kanhaiya @kcubeterm"
TERMUX_PKG_VERSION="3.0.0"
TERMUX_PKG_DEPENDS="nmap"
TERMUX_PKG_SRCURL="https://github.com/RustScan/RustScan/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=a1685b3fc524cbfea4bafdfd61e1f183a896b7c87d0343196c5ba8641581751f
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust

	rm -r Makefile
}
