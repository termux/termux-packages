TERMUX_PKG_HOMEPAGE=https://github.com/alok8bb/cloneit
TERMUX_PKG_DESCRIPTION="A cli tool to download specific GitHub directories or files"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_GIT_COMMIT=58e9213ba5af457e76a7ea55696eb77f6d0d9025
TERMUX_PKG_GIT_COMMIT_DATE=2025.07.22
TERMUX_PKG_VERSION=${TERMUX_PKG_GIT_COMMIT_DATE//./}
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="git+https://github.com/alok8bb/cloneit"
TERMUX_PKG_SHA256=69e5d916bb6ce319234102b7efef705b2be75b2041eaccce9bcfc5cdb57e1198
TERMUX_PKG_GIT_BRANCH="master"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_DEPENDS="openssl"

termux_step_make() {
	termux_setup_rust

	cargo build --jobs $TERMUX_PKG_MAKE_PROCESSES --target $CARGO_TARGET_NAME --release
}

termux_step_make_install() {
	install -Dm700 -t $TERMUX_PREFIX/bin target/${CARGO_TARGET_NAME}/release/cloneit
}
