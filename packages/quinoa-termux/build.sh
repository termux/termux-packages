TERMUX_PKG_HOMEPAGE=https://github.com/Ribco/quinoa-termux
TERMUX_PKG_DESCRIPTION="Command-line system and network diagnostics for Termux"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Quinoa Studio <robco887@gmail.com>"
TERMUX_PKG_VERSION=1.1.1
TERMUX_PKG_SRCURL="https://github.com/Ribco/quinoa-termux/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=df0fb12b4dab4bc5d6e0b90a5b6659acbeed67d5ff0270392dc7109162b10fd0
TERMUX_PKG_DEPENDS="curl"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
    :
}

termux_step_make_install() {
    install -Dm755 src/qtn "$TERMUX_PREFIX/bin/qtn"
    chmod 755 "$TERMUX_PREFIX/bin/qtn"
}
