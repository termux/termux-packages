TERMUX_PKG_HOMEPAGE="https://github.com/bee-san/RustScan"
TERMUX_PKG_DESCRIPTION="The modern,fast,smart and effective port scanner"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="Krishna Kanhaiya @kcubeterm"
TERMUX_PKG_VERSION="4.0.1"
TERMUX_PKG_DEPENDS="nmap"
TERMUX_PKG_SRCURL="https://github.com/RustScan/RustScan/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=cee8128152cbed0c342c1f8da650e6059d13499329e66031769a30a6be1215f6
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust

	rm -r Makefile
}
