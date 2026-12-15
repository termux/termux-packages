TERMUX_PKG_HOMEPAGE=https://github.com/zompinc/tabhand
TERMUX_PKG_DESCRIPTION="Lets an AI agent use your own browser, including Firefox for Android, over MCP"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.2.29"
TERMUX_PKG_SRCURL="https://github.com/zompinc/tabhand/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=57aebc13436594a799e2cd5b03479ca34e651727f82c227a053658f3b80f4eae
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust
	# Build with Termux's toolchain, not the one the project pins.
	rm -f rust-toolchain.toml
}

termux_step_make() {
	# The source archive has no git history to take the version from, and
	# updates come from pkg, not `tabhand update`.
	TABHAND_VERSION="$TERMUX_PKG_VERSION" TABHAND_PACKAGE_MANAGER=termux \
		cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release --no-default-features --bin tabhand
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "target/${CARGO_TARGET_NAME}/release/tabhand"
}
