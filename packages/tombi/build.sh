TERMUX_PKG_HOMEPAGE=https://tombi-toml.github.io/tombi/
TERMUX_PKG_DESCRIPTION="TOML formatter, linter, and language server"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.11.3"
TERMUX_PKG_SRCURL=https://github.com/tombi-toml/tombi/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=eade922c86cad61a7c418f07a82791ce471a1be93e3421c105d2c9dfcbf1d08e
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='v\K\d+\.\d+\.\d+'
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release \
		--package tombi-cli
}

termux_step_make_install() {
	install -Dm755 target/"$CARGO_TARGET_NAME"/release/tombi \
		"$TERMUX_PREFIX/bin/tombi"
}
