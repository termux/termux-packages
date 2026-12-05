TERMUX_PKG_HOMEPAGE=https://github.com/Ribco/quinoa-hub
TERMUX_PKG_DESCRIPTION="Universal software ecosystem and package manager"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Ribco"
TERMUX_PKG_VERSION=0.7.0
TERMUX_PKG_SRCURL="https://github.com/Ribco/quinoa-hub/archive/10d2f7f9fd80c40d64f773637871e6e394086431.tar.gz"
TERMUX_PKG_SHA256=
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_BUILD_DEPENDS="golang"

termux_step_make() {
    CGO_ENABLED=0 go build         -trimpath         -ldflags="-s -w"         -o qhub         ./cmd/qhub
}

termux_step_make_install() {
    install -Dm755 qhub "$TERMUX_PREFIX/bin/qhub"
    ln -sf qhub "$TERMUX_PREFIX/bin/quinoa"
}
