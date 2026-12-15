TERMUX_PKG_HOMEPAGE="https://github.com/etesync/libetebase"
TERMUX_PKG_DESCRIPTION="Etebase C library"
TERMUX_PKG_LICENSE="BSD"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.6.0"
TERMUX_PKG_SRCURL="https://github.com/etesync/libetebase/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=519d40bcd093b01d608e2cb987cd5d45c07c4ce4c3b23eda6ecddcbc6e0a48b1
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_DEPENDS="libc++, libsodium, openssl"

termux_step_pre_configure() {
	termux_setup_rust
	export CARGO_BUILD_TARGET=$CARGO_TARGET_NAME
	export OPENSSL_DIR=$TERMUX_PREFIX

	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DRust_CARGO_TARGET=$CARGO_TARGET_NAME"
}

termux_step_post_make_install() {
	mv "$TERMUX_PREFIX/lib/libetebase.so" "$TERMUX_PREFIX/lib/libetebase.so.0"
	ln -s libetebase.so.0 "$TERMUX_PREFIX/lib/libetebase.so"
}
