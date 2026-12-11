TERMUX_PKG_HOMEPAGE=https://github.com/benlinton/slugify
TERMUX_PKG_DESCRIPTION="Bash command that converts filenames and directories to a web friendly format"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_GIT_COMMIT=4528e8ecc2de14f76dfc76d045635beed138fb39
TERMUX_PKG_VERSION=2016.01.23
TERMUX_PKG_SRCURL="git+https://github.com/benlinton/slugify"
TERMUX_PKG_SHA256=f629ae6fb1ed2b3e51497502528996e36c135cfc81a8fc659fdc4ab73a6a4077
TERMUX_PKG_GIT_BRANCH=master
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_DEPENDS=bash
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make_install() {
	install -D slugify -t "$TERMUX_PREFIX/bin"
	install -D slugify.1 -t "$TERMUX_PREFIX/share/man/man1"
}
