TERMUX_PKG_HOMEPAGE=https://github.com/DDoSolitary/okc-agents
TERMUX_PKG_DESCRIPTION="OpenKeychain agents for GnuPG and OpenSSH"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=0.1.2
TERMUX_PKG_REVISION=2
TERMUX_PKG_SRCURL="https://github.com/DDoSolitary/okc-agents/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9292044aac8d20723e4c9a157e1a4968ef0266d75643411ebc34f75d9d76af7e
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust
}
