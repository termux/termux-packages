TERMUX_PKG_HOMEPAGE=https://github.com/samvallad33/vestige
TERMUX_PKG_DESCRIPTION="Local Rust safety kernel, signed audit log, and deterministic memory MCP server for AI coding agents"
TERMUX_PKG_LICENSE="AGPL-3.0"
TERMUX_PKG_MAINTAINER="@samvallad33"
TERMUX_PKG_VERSION="7.2.1"
TERMUX_PKG_SRCURL="https://github.com/samvallad33/vestige/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=d4d2ad1c2eb2092ee7d5e57443929875cac37296ccc58f64988694d1f5eedfaa
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release --locked -p vestige-mcp --no-default-features
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release --locked -p vestige-upgrade
}

termux_step_make_install() {
	for bin in vestige-mcp vestige vestige-restore vestige-upgrade; do
		install -Dm755 "target/${CARGO_TARGET_NAME}/release/${bin}" "${TERMUX_PREFIX}/bin/${bin}"
	done
}
