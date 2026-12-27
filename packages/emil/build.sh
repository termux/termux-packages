TERMUX_PKG_HOMEPAGE=https://github.com/nicholascarroll/emil
TERMUX_PKG_DESCRIPTION="Minimalist Emacs-style terminal text editor"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="LICENSE-MIT"
TERMUX_PKG_MAINTAINER="Nicholas Carroll <nicholascarroll@tutanota.com>"
TERMUX_PKG_VERSION=1.1.0
TERMUX_PKG_SRCURL=https://github.com/nicholascarroll/emil/releases/download/1.1.0/emil-1.1.0.tar.gz
TERMUX_PKG_SHA256=523bd3ae56c734cb653df4ad94ec4fd45f4287310264ab40eb42e22c28c31731
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
    make android
}
termux_step_make_install() {
    make install PREFIX="$TERMUX_PREFIX"
}
