TERMUX_PKG_HOMEPAGE=https://github.com/carc3lt1/lux-carc
TERMUX_PKG_DESCRIPTION="Spanish-syntax programming language compiling to WebAssembly with explicit capabilities"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@carc3lt1"
TERMUX_PKG_VERSION="5.0.4"
TERMUX_PKG_SRCURL=https://github.com/carc3lt1/lux-carc/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=55439c0e641fcbe40f48126bae1eddd4e34b5d30b5552d4b508be2afd64e9fa0
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_CONFLICTS="lux"

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release --locked
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "target/${CARGO_TARGET_NAME}/release/lux"
}
