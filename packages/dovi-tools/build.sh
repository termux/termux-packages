TERMUX_PKG_HOMEPAGE=https://github.com/quietvoid/dovi_tool
TERMUX_PKG_DESCRIPTION="CLI tool combining multiple utilities for working with Dolby Vision"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@dev-saifan"
TERMUX_PKG_VERSION="2.3.4"
TERMUX_PKG_SRCURL=https://github.com/quietvoid/dovi_tool/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=15b5cb68b3598e51ca968316443c9fb9597b6230e9d692cb4e641d54505a97ec
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_rust
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release --no-default-features --features internal-font
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "target/${CARGO_TARGET_NAME}/release/dovi_tool"
}
