TERMUX_PKG_HOMEPAGE=https://github.com/Aloxaf/silicon
TERMUX_PKG_DESCRIPTION="Silicon is an alternative to Carbon implemented in Rust"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Yaksh Bariya <thunder-coding@termux.dev>"
TERMUX_PKG_VERSION="0.6.0"
TERMUX_PKG_SRCURL="https://github.com/Aloxaf/silicon/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=265912240fd2a75cfea1538f711c844cf27b7dfe673e5b287d7aab9852702f7d
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	termux_setup_rust

	cargo vendor vendor >/dev/null
	find vendor -mindepth 1 -maxdepth 1 -type d \
		! -wholename vendor/arboard \
		! -wholename vendor/x11rb-protocol \
		-exec rm -rf '{}' \;
	patch --silent -p1 -d vendor/arboard < "$TERMUX_PKG_BUILDER_DIR/arboard.diff"
	sed "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$TERMUX_PKG_BUILDER_DIR/x11rb-protocol.diff" |
		patch --silent -p1 -d vendor/x11rb-protocol
	patch --silent -p1 < "$TERMUX_PKG_BUILDER_DIR/Cargo.toml.diff"
}

termux_step_make() {
	cargo build --jobs $TERMUX_PKG_MAKE_PROCESSES --target $CARGO_TARGET_NAME --release
}

termux_step_make_install() {
	install -Dm755 -t $TERMUX_PREFIX/bin target/${CARGO_TARGET_NAME}/release/silicon
}
